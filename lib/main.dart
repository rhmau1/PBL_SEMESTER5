import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/history_item.dart';
import 'pages/detection_page.dart';
import 'pages/dictionary_page.dart';
import 'pages/history_page.dart';
import 'pages/home_page.dart';
import 'providers/history_provider.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/localized_material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: MyApp()));
}

const languagePreferenceKey = 'app_language';
const themePreferenceKey = 'app_dark_mode';

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.cameraEnabled = true});

  final bool cameraEnabled;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String _languageCode = 'id';
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadThemeMode();
  }

  Future<void> _loadLanguage() async {
    final preferences = await SharedPreferences.getInstance();
    final languageCode = preferences.getString(languagePreferenceKey);
    if (!mounted || (languageCode != 'id' && languageCode != 'en')) return;
    setState(() => _languageCode = languageCode!);
  }

  Future<void> _setLanguage(String languageCode) async {
    if (languageCode == _languageCode) return;
    setState(() => _languageCode = languageCode);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(languagePreferenceKey, languageCode);
  }

  Future<void> _loadThemeMode() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(
      () => _isDarkMode = preferences.getBool(themePreferenceKey) ?? false,
    );
  }

  Future<void> _setDarkMode(bool enabled) async {
    if (enabled == _isDarkMode) return;
    setState(() => _isDarkMode = enabled);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(themePreferenceKey, enabled);
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF2864F0);
    final home = HomeShell(
      cameraEnabled: widget.cameraEnabled,
      onLanguageChanged: _setLanguage,
      onThemeChanged: _setDarkMode,
    );
    return MaterialApp(
      title: 'LatihIsyarat',
      debugShowCheckedModeBanner: false,
      locale: Locale(_languageCode),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => AppLanguageScope(
        languageCode: _languageCode,
        child: child ?? const SizedBox.shrink(),
      ),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        fontFamily: 'Roboto',
        useMaterial3: true,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2864F0),
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF7FA8FF),
          onPrimary: const Color(0xFF061942),
          primaryContainer: const Color(0xFF1A2F5A),
          onPrimaryContainer: const Color(0xFFEAF0FF),
          secondary: const Color(0xFFA3BAE8),
          onSecondary: const Color(0xFF0E1B33),
          secondaryContainer: const Color(0xFF1F2B42),
          onSecondaryContainer: const Color(0xFFE2EAFA),
          surface: const Color(0xFF0F1522),
          onSurface: const Color(0xFFF8FAFC),
          onSurfaceVariant: const Color(0xFFCBD5E1),
          surfaceContainerLowest: const Color(0xFF090D16),
          surfaceContainerLow: const Color(0xFF151C2C),
          surfaceContainer: const Color(0xFF1A2234),
          surfaceContainerHigh: const Color(0xFF212B40),
          surfaceContainerHighest: const Color(0xFF2A354D),
          outline: const Color(0xFF64748B),
          outlineVariant: const Color(0xFF2D3A54),
          error: const Color(0xFFFF7A80),
          onError: const Color(0xFF42060B),
        ),
        scaffoldBackgroundColor: const Color(0xFF090D16),
        fontFamily: 'Roboto',
        useMaterial3: true,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
        ),
      ),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: SplashScreen(
        nextScreen: home,
        firstLaunchScreen: OnboardingScreen(nextScreen: home),
      ),
    );
  }
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({
    super.key,
    required this.cameraEnabled,
    required this.onLanguageChanged,
    required this.onThemeChanged,
  });

  final bool cameraEnabled;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<bool> onThemeChanged;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _selectedIndex = 0;
  int _detectionInitialTab = 0;
  bool _detectionBusy = false;

  void _navigate(int index) {
    if (_detectionBusy || index == _selectedIndex) return;
    _detectionInitialTab = 0;
    setState(() => _selectedIndex = index);
  }

  void _openUpload() {
    if (_detectionBusy) return;
    setState(() {
      _selectedIndex = 1;
      _detectionInitialTab = 2;
    });
  }

  Future<void> _saveResult(HistoryItem item) =>
      ref.read(historyProvider.notifier).addHistory(item);

  @override
  Widget build(BuildContext context) {
    final languageCode = appLanguageCode(context);
    final page = switch (_selectedIndex) {
      0 => HomePage(
        onNavigate: _navigate,
        onUploadTap: _openUpload,
        languageCode: languageCode,
        onLanguageChanged: widget.onLanguageChanged,
        onThemeChanged: widget.onThemeChanged,
      ),
      1 => DetectionPage(
        cameraEnabled: widget.cameraEnabled,
        initialTab: _detectionInitialTab,
        onResultSaved: _saveResult,
        onBusyChanged: (busy) {
          if (mounted && busy != _detectionBusy) {
            setState(() => _detectionBusy = busy);
          }
        },
      ),
      2 => const DictionaryPage(),
      _ => const HistoryPage(),
    };
    return Scaffold(
      body: page,
      bottomNavigationBar: AppBottomNav(
        currentIndex: _selectedIndex,
        onSelected: _navigate,
        enabled: !_detectionBusy,
      ),
    );
  }
}
