import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_language/main.dart';
import 'package:sign_language/models/badge_item.dart';
import 'package:sign_language/models/history_item.dart';
import 'package:sign_language/models/sign_guide_item.dart';
import 'package:sign_language/pages/dictionary_page.dart';
import 'package:sign_language/pages/home_page.dart';
import 'package:sign_language/providers/history_provider.dart';
import 'package:sign_language/screens/camera_screen.dart';
import 'package:sign_language/services/database_helper.dart';
import 'package:sign_language/widgets/localized_material.dart';
import 'package:sign_language/widgets/localized_material.dart' as localized;

class _ShellHistoryStore implements HistoryStore {
  final List<HistoryItem> rows = [];

  @override
  Future<List<HistoryItem>> getAllHistory() async => List.of(rows);

  @override
  Future<HistoryItem> insertHistory(HistoryItem item) async {
    final saved = item.copyWith(id: rows.length + 1);
    rows.insert(0, saved);
    return saved;
  }

  @override
  Future<int> deleteHistory(int id) async {
    rows.removeWhere((item) => item.id == id);
    return 1;
  }

  @override
  Future<int> deleteAllHistory() async {
    final count = rows.length;
    rows.clear();
    return count;
  }
}

Future<void> _showApp(
  WidgetTester tester, {
  _ShellHistoryStore? store,
  bool isDarkMode = false,
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding_completed': true,
    themePreferenceKey: isDarkMode,
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        historyStoreProvider.overrideWithValue(store ?? _ShellHistoryStore()),
      ],
      child: const MyApp(cameraEnabled: false),
    ),
  );
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

Future<void> _navigate(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BottomNavigationBar),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(BottomNavigationBar), findsOneWidget);
}

Finder _renderedText(String text) => find.byWidgetPredicate(
  (widget) =>
      widget is RichText &&
      widget.text.toPlainText(includeSemanticsLabels: false) == text,
);

void main() {
  test('English localization covers text shown in app detail screens', () {
    expect(translateAppText('Sumber Media', 'en'), 'Media Source');
    expect(translateAppText('Waktu Deteksi', 'en'), 'Detection Time');
    expect(translateAppText('Model Deteksi', 'en'), 'Detection Model');
    expect(
      translateAppText(
        'Akurasi yang diberikan belum tentu 100% benar pada setiap kondisi pencahayaan atau sudut pengambilan.',
        'en',
      ),
      'Results may not be 100% accurate under every lighting condition or camera angle.',
    );
    expect(
      translateAppText(
        'Pastikan untuk selalu melakukan cek manual di halaman Kamus Isyarat jika hasil deteksi terasa meragukan atau tidak sesuai.',
        'en',
      ),
      'Always manually verify results in the Sign Dictionary if a detection seems uncertain or incorrect.',
    );
    expect(
      translateAppText(
        'Jadikan hasil deteksi sebagai sarana latihan dan evaluasi, bukan tolok ukur mutlak.',
        'en',
      ),
      'Use detection results for practice and evaluation, not as an absolute measure.',
    );
    expect(
      translateAppText('Selesaikan sesi latihan pertamamu.', 'en'),
      'Complete your first practice session.',
    );
    expect(
      translateAppText('3 dari 5 lencana diraih', 'en'),
      '3 of 5 badges earned',
    );
    expect(
      translateAppText('Target berikutnya: Sempurna', 'en'),
      'Next goal: Perfect',
    );
    expect(
      translateAppText('Huruf A–Y dipelajari', 'en'),
      'Letters A–Y learned',
    );
    expect(
      translateAppText('Lanjut Latihan · Huruf K–O', 'en'),
      'Continue Practice · Letters K–O',
    );
    expect(
      translateAppText('5 huruf baru dipelajari', 'en'),
      '5 new letters learned',
    );
    expect(
      translateAppText(
        'Kamu telah mempelajari 15 huruf alfabet. Itu 15 cara baru untuk terhubung.',
        'en',
      ),
      'You have learned 15 letters of the alphabet. That is 15 new ways to connect.',
    );
    expect(
      translateAppText('Pelajari 15 huruf alfabet.', 'en'),
      'Learn 15 letters of the alphabet.',
    );
    expect(
      translateAppText('Kepalkan tangan, ibu jari di sisi luar.', 'en'),
      'Make a fist with your thumb on the outside.',
    );
    expect(
      translateAppText('Upload gambar · 2026-12-07 23:08:33', 'en'),
      'Uploaded image · 2026-12-07 23:08:33',
    );
    for (final item in signGuideItems) {
      expect(
        translateAppText(item.instruction, 'en'),
        isNot(item.instruction),
        reason: 'Sign guide instruction for ${item.letter} must be translated',
      );
    }
    for (final badge in BadgeItem.allBadges) {
      expect(
        translateAppText(badge.requirement, 'en'),
        isNot(badge.requirement),
        reason: 'Requirement for ${badge.id} must be translated',
      );
      expect(
        translateAppText(badge.description, 'en'),
        isNot(badge.description),
        reason: 'Description for ${badge.id} must be translated',
      );
    }
    expect(translateAppText('Sumber Media', 'id'), 'Sumber Media');
  });

  testWidgets('language scope applies translations to rendered widgets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const AppLanguageScope(
          languageCode: 'en',
          child: Scaffold(body: localized.Text('Sumber Media')),
        ),
      ),
    );
    expect(_renderedText('Media Source'), findsOneWidget);
  });

  testWidgets('Home menu opens camera Video, Foto, and Upload', (tester) async {
    await _showApp(tester);
    expect(find.text('Deteksi Kamera'), findsOneWidget);
    expect(find.text('Kamus Isyarat'), findsOneWidget);
    expect(find.text('Riwayat Deteksi'), findsOneWidget);
    await tester.tap(find.text('Deteksi Kamera'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Foto'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    var camera = tester.widget<CameraScreen>(find.byType(CameraScreen));
    expect(camera.cameraEnabled, isFalse);
    expect(camera.photoMode, isFalse);

    await tester.tap(find.text('Foto'));
    await tester.pumpAndSettle();
    camera = tester.widget<CameraScreen>(find.byType(CameraScreen));
    expect(camera.photoMode, isTrue);
    expect(find.text('Kamera dinonaktifkan untuk pengujian.'), findsOneWidget);

    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.byType(CameraScreen), findsNothing);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'language flag buttons update the app UI and save the selection',
    (tester) async {
      final store = _ShellHistoryStore();
      await store.insertHistory(
        const HistoryItem(
          gesture: 'A',
          accuracy: '90%',
          date: '2026-12-07',
          time: '23:08:33',
          source: 'upload',
          modelId: 'svm_hog',
        ),
      );
      await _showApp(tester, store: store);
      expect(find.text('Deteksi Kamera'), findsOneWidget);
      final indonesianRed = find.descendant(
        of: find.byKey(const ValueKey('language-id')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox && widget.color == const Color(0xFFFF0000),
        ),
      );
      final americanRedStripes = find.descendant(
        of: find.byKey(const ValueKey('language-en')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox && widget.color == const Color(0xFFB22234),
        ),
      );
      final flagOutlines = find.descendant(
        of: find.byKey(const ValueKey('language-id')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.position == DecorationPosition.foreground &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).border != null,
        ),
      );
      expect(tester.getSize(indonesianRed).width, greaterThan(0));
      expect(tester.getSize(americanRedStripes.first).width, greaterThan(0));
      expect(flagOutlines, findsOneWidget);
      Semantics languageButton(String key) => tester.widget<Semantics>(
        find
            .descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(languageButton('language-id').properties.selected, isTrue);
      expect(languageButton('language-en').properties.selected, isFalse);

      await tester.tap(find.byKey(const ValueKey('language-en')));
      await tester.pumpAndSettle();

      expect(_renderedText('Camera Detection'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(languageButton('language-id').properties.selected, isFalse);
      expect(languageButton('language-en').properties.selected, isTrue);
      expect(translateAppText('Semua deteksi', 'en'), 'All detections');
      expect(translateAppText('Kamera', 'en'), 'Camera');
      expect(translateAppText('Upload gambar', 'en'), 'Uploaded image');
      expect(translateAppText('PANDUAN ASL', 'en'), 'ASL GUIDE');
      expect(
        translateAppText('Sesi latihan aktif · 1 item', 'en'),
        'Active practice session · 1 item',
      );
      expect(
        translateAppText('Sesi latihan aktif · 23 item', 'en'),
        'Active practice session · 23 items',
      );
      expect(
        translateAppText('Memproses gambar 2...', 'en'),
        'Processing image 2...',
      );
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(
        _renderedText('Uploaded image · 2026-12-07 23:08:33'),
        findsOneWidget,
      );
      await tester.tap(find.text('Dictionary'));
      await tester.pumpAndSettle();
      expect(_renderedText('Sign Dictionary'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('dictionary-letter-A')));
      await tester.pumpAndSettle();
      expect(
        _renderedText('Make a fist with your thumb on the outside.'),
        findsOneWidget,
      );
      await tester.tap(_renderedText('Got it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('language-id')));
      await tester.pumpAndSettle();
      expect(_renderedText('Deteksi Kamera'), findsOneWidget);
      expect(languageButton('language-id').properties.selected, isTrue);
      expect(languageButton('language-en').properties.selected, isFalse);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getString(languagePreferenceKey), 'id');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('theme switch applies dark mode and saves the selection', (
    tester,
  ) async {
    await _showApp(tester);

    expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('theme-switch')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      Theme.of(tester.element(find.byType(HomePage))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Kamus Isyarat'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(DictionaryPage))).brightness,
      Brightness.dark,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(themePreferenceKey), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sun action switches dark mode to light and persists it', (
    tester,
  ) async {
    await _showApp(tester, isDarkMode: true);

    expect(
      Theme.of(tester.element(find.byKey(const ValueKey('theme-switch'))))
          .brightness,
      Brightness.dark,
    );
    final darkScheme = Theme.of(
      tester.element(find.byKey(const ValueKey('theme-switch'))),
    ).colorScheme;
    expect(darkScheme.onSurface, const Color(0xFFF8FAFC));
    expect(darkScheme.onSurfaceVariant, const Color(0xFFCBD5E1));
    expect(darkScheme.primary, const Color(0xFF7FA8FF));
    final shortcutIcon = tester.widget<Icon>(
      find.byIcon(Icons.menu_book_rounded).first,
    );
    expect(shortcutIcon.color, darkScheme.primary);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('theme-switch')))
          .tooltip,
      'Beralih ke tema terang',
    );

    await tester.tap(find.byKey(const ValueKey('theme-switch')));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.byKey(const ValueKey('theme-switch'))))
          .brightness,
      Brightness.light,
    );
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('theme-switch')))
          .tooltip,
      'Beralih ke tema gelap',
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool(themePreferenceKey), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home upload action opens the Upload detection mode', (
    tester,
  ) async {
    await _showApp(tester);
    final uploadAction = find.text('Deteksi dari upload');
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(uploadAction);
    await tester.pumpAndSettle();
    expect(find.byType(CameraScreen), findsNothing);
    expect(find.text('Uji Gambar'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kamus uses hand photos and opens letter instructions', (
    tester,
  ) async {
    await _showApp(tester);
    await tester.tap(find.text('Kamus Isyarat'));
    await tester.pumpAndSettle();
    expect(find.text('Rumus Sign Language'), findsOneWidget);
    final images = tester.widgetList<Image>(find.byType(Image));
    expect(
      images.any(
        (image) =>
            image.image is AssetImage &&
            (image.image as AssetImage).assetName == 'assets/signs/a.png',
      ),
      isTrue,
    );
    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();
    expect(find.text('Bentuk tangan huruf A'), findsOneWidget);
    expect(
      find.text('Kepalkan tangan, ibu jari di sisi luar.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kamus letter detail modal follows the dark theme', (
    tester,
  ) async {
    final theme = ThemeData.dark();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const DictionaryPage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('dictionary-letter-A')));
    await tester.pumpAndSettle();

    final title = find.text('Bentuk tangan huruf A');
    expect(title, findsOneWidget);
    expect(tester.widget<Text>(title).style?.color, theme.colorScheme.onSurface);

    final detailCard = tester.widget<Container>(
      find.ancestor(of: title, matching: find.byType(Container)).first,
    );
    expect(
      (detailCard.decoration! as BoxDecoration).color,
      theme.colorScheme.surfaceContainerLow,
    );

    final sheetMaterial = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('PANDUAN ASL'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(sheetMaterial.color, theme.colorScheme.surface);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared navigation shows persistent history with one nav bar', (
    tester,
  ) async {
    final store = _ShellHistoryStore();
    await store.insertHistory(
      HistoryItem.fromDetection(
        gesture: 'ABC',
        confidence: 0.93,
        source: 'video',
      ),
    );
    await _showApp(tester, store: store);
    await tester.tap(find.text('Riwayat Deteksi'));
    await tester.pumpAndSettle();
    expect(find.text('ABC'), findsOneWidget);
    expect(find.textContaining('Keyakinan model: 93.0%'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    await _navigate(tester, 'Beranda');
    expect(find.text('Deteksi Kamera'), findsOneWidget);
    await _navigate(tester, 'Deteksi');
    expect(find.byType(CameraScreen), findsOneWidget);
    await _navigate(tester, 'Kamus');
    expect(find.text('Rumus Sign Language'), findsOneWidget);
    await _navigate(tester, 'Riwayat');
    expect(find.text('ABC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
