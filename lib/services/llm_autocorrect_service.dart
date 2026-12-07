import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

enum AutocorrectStatus { corrected, alreadyValid, noMatch }

class AutocorrectResult {
  const AutocorrectResult({
    required this.status,
    required this.original,
    this.suggestions = const [],
  });

  factory AutocorrectResult.noMatch(String original) =>
      AutocorrectResult(status: AutocorrectStatus.noMatch, original: original);

  final AutocorrectStatus status;
  final String original;
  final List<String> suggestions;

  bool get hasSuggestions =>
      status == AutocorrectStatus.corrected && suggestions.isNotEmpty;
}

class LlmAutocorrectService {
  LlmAutocorrectService._();

  static final instance = LlmAutocorrectService._();
  static final _baseUrl = Uri.tryParse(
    const String.fromEnvironment(
      'AUTOCORRECT_BASE_URL',
      defaultValue: 'https://latihisyarat.149-41-202-18.sslip.io',
    ),
  );
  static const _tokenKey = 'autocorrect_installation_token';
  static final _tokenFormat = RegExp(r'^[A-Za-z0-9_-]{43}$');

  final _preferences = SharedPreferencesAsync();
  final Map<String, AutocorrectResult> _cache = {};
  Future<String?>? _pendingRegistration;

  Future<AutocorrectResult> correctWord(String rawSequence) async {
    final sequence = rawSequence.trim().toUpperCase();
    final noMatch = AutocorrectResult.noMatch(sequence);
    final baseUrl = _baseUrl;
    if (!RegExp(r'^[A-Z]{2,120}$').hasMatch(sequence) ||
        baseUrl == null ||
        baseUrl.scheme != 'https' ||
        baseUrl.host.isEmpty ||
        baseUrl.userInfo.isNotEmpty) {
      return noMatch;
    }

    if (_cache[sequence] case final cached?) return cached;

    try {
      final token = await _installationToken(baseUrl);
      if (token == null) return noMatch;
      final endpoint = baseUrl.resolve('/v1/autocorrect');
      var (statusCode, payload) = await _post(endpoint, {
        'text': sequence,
      }, token: token);
      if (statusCode == 401) {
        final renewedToken = await _installationToken(baseUrl, rejected: token);
        if (renewedToken == null) return noMatch;
        (statusCode, payload) = await _post(endpoint, {
          'text': sequence,
        }, token: renewedToken);
      }
      if (statusCode != 200 || payload == null) return noMatch;

      final status = switch (payload['status']) {
        'corrected' => AutocorrectStatus.corrected,
        'already_valid' => AutocorrectStatus.alreadyValid,
        'no_match' => AutocorrectStatus.noMatch,
        _ => null,
      };
      final suggestions = payload['suggestions'];
      if (status == null || suggestions is! List) return noMatch;
      final result = AutocorrectResult(
        status: status,
        original: sequence,
        suggestions: status == AutocorrectStatus.corrected
            ? suggestions.whereType<String>().take(3).toList(growable: false)
            : const [],
      );
      _cache[sequence] = result;
      return result;
    } on Exception {
      return noMatch;
    }
  }

  Future<String?> _installationToken(Uri baseUrl, {String? rejected}) {
    return _pendingRegistration ??= _readOrRegister(
      baseUrl,
      rejected,
    ).whenComplete(() => _pendingRegistration = null);
  }

  Future<String?> _readOrRegister(Uri baseUrl, String? rejected) async {
    final token = await _preferences.getString(_tokenKey);
    if (token != null && token != rejected && _tokenFormat.hasMatch(token)) {
      return token;
    }

    final (statusCode, payload) = await _post(
      baseUrl.resolve('/v1/installations'),
      {},
    );
    final newToken = payload?['token'];
    if (statusCode != 201 ||
        newToken is! String ||
        !_tokenFormat.hasMatch(newToken)) {
      return null;
    }
    await _preferences.setString(_tokenKey, newToken);
    return newToken;
  }

  Future<(int, Map<String, dynamic>?)> _post(
    Uri uri,
    Map<String, String> body, {
    String? token,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      return await _readReply(client, uri, body, token).timeout(
        token == null
            ? const Duration(seconds: 8)
            : const Duration(seconds: 22),
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<(int, Map<String, dynamic>?)> _readReply(
    HttpClient client,
    Uri uri,
    Map<String, String> body,
    String? token,
  ) async {
    final request = await client.postUrl(uri);
    request.followRedirects = false;
    request.headers.contentType = ContentType.json;
    if (token != null) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    request.write(jsonEncode(body));

    final response = await request.close();
    if (response.statusCode != 200 && response.statusCode != 201) {
      return (response.statusCode, null);
    }
    final bytes = <int>[];
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 4096) {
        return (response.statusCode, null);
      }
      bytes.addAll(chunk);
    }
    final payload = jsonDecode(utf8.decode(bytes));
    return (
      response.statusCode,
      payload is Map<String, dynamic> ? payload : null,
    );
  }
}
