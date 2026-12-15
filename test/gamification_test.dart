import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_language/main.dart';
import 'package:sign_language/models/gamification_progress.dart';
import 'package:sign_language/models/history_item.dart';
import 'package:sign_language/pages/badges_page.dart';
import 'package:sign_language/pages/learning_progress_page.dart';
import 'package:sign_language/providers/history_provider.dart';
import 'package:sign_language/services/database_helper.dart';
import 'package:sign_language/widgets/badge_unlocked_dialog.dart';
import 'package:sign_language/widgets/session_complete_sheet.dart';

class _FakeHistoryStore implements HistoryStore {
  final List<HistoryItem> rows;
  _FakeHistoryStore([this.rows = const []]);

  @override
  Future<List<HistoryItem>> getAllHistory() async => List.of(rows);
  @override
  Future<HistoryItem> insertHistory(HistoryItem item) async => item;
  @override
  Future<int> deleteHistory(int id) async => 1;
  @override
  Future<int> deleteAllHistory() async => rows.length;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});
  });

  group('GamificationProgress Unit Tests', () {
    test('empty history gives 0 progress and 0 badges', () {
      final progress = GamificationProgress.fromHistory([]);
      expect(progress.totalAttempts, 0);
      expect(progress.practicedLetters, isEmpty);
      expect(progress.streakDays, 0);
      expect(progress.unlockedCount, 0);
      expect(progress.unlockedBadges, isEmpty);
      expect(progress.nextBadge?.id, 'keep_learning');
    });

    test('1 detection unlocks Keep learning badge', () {
      final items = [
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: 0.95,
          source: 'video',
        ),
      ];
      final progress = GamificationProgress.fromHistory(items);
      expect(progress.totalAttempts, 1);
      expect(progress.practicedLetters, {'A'});
      expect(progress.unlockedCount, 1);
      expect(progress.unlockedBadges.first.id, 'keep_learning');
      expect(progress.nextBadge?.id, 'good');
    });

    test('5 unique letters unlock Good badge', () {
      final items = ['A', 'B', 'C', 'D', 'E'].map((letter) {
        return HistoryItem.fromDetection(
          gesture: letter,
          confidence: 0.9,
          source: 'photo',
        );
      }).toList();

      final progress = GamificationProgress.fromHistory(items);
      expect(progress.practicedLetters.length, 5);
      expect(progress.unlockedCount, 2); // keep_learning + good
      expect(
        progress.unlockedBadges.map((b) => b.id).toSet(),
        {'keep_learning', 'good'},
      );
      expect(progress.nextBadge?.id, 'excellent');
    });

    test('15 unique letters unlock Excellent badge', () {
      final letters = 'ABCDEFGHIKLMNOP'.split(''); // 15 letters
      final items = letters.map((l) {
        return HistoryItem.fromDetection(
          gesture: l,
          confidence: 0.9,
          source: 'video',
        );
      }).toList();

      final progress = GamificationProgress.fromHistory(items);
      expect(progress.practicedLetters.length, 15);
      expect(progress.unlockedCount, 3); // keep_learning + good + excellent
      expect(
        progress.unlockedBadges.map((b) => b.id).toSet(),
        {'keep_learning', 'good', 'excellent'},
      );
      expect(progress.nextBadge?.id, 'perfect');
    });

    test('24 letters unlock Perfect badge', () {
      final letters = 'ABCDEFGHIKLMNOPQRSTUVWXY'.split(''); // 24 letters
      final items = letters.map((l) {
        return HistoryItem.fromDetection(
          gesture: l,
          confidence: 0.9,
          source: 'video',
        );
      }).toList();

      final progress = GamificationProgress.fromHistory(items);
      expect(progress.practicedLetters.length, 24);
      expect(progress.unlockedCount, 4); // keep, good, excellent, perfect
      expect(
        progress.unlockedBadges.map((b) => b.id).toSet(),
        {'keep_learning', 'good', 'excellent', 'perfect'},
      );
      expect(progress.nextBadge?.id, 'impossible');
    });

    test('calculates totalXp and per-session XP incrementally', () {
      // Ordered newest-first just like SQLite / HistoryNotifier
      final items = [
        HistoryItem.fromDetection(
          gesture: 'BC',
          confidence: 0.9,
          source: 'video',
        ),
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: 0.9,
          source: 'video',
        ),
        HistoryItem.fromDetection(
          gesture: 'AB',
          confidence: 0.9,
          source: 'video',
        ),
      ];

      final progress = GamificationProgress.fromHistory(items);
      // 3 sessions * 20 + 3 unique letters (A, B, C) * 20 = 120 XP
      expect(progress.totalXp, 120);
      // Oldest 'AB': 20 + 2*20 = 60 XP
      // Middle 'A': 20 + 0*20 = 20 XP (A already learned)
      // Newest 'BC': 20 + 1*20 = 40 XP (B already learned, C is new)
      expect(progress.recentHistoryXp, [40, 20, 60]);
      expect(progress.xpForRecentHistoryAt(0), 40);
      expect(progress.xpForRecentHistoryAt(1), 20);
      expect(progress.xpForRecentHistoryAt(2), 60);
    });
  });

  group('BadgesPage UI Tests', () {
    testWidgets('achievement detail sheet follows the dark theme', (
      tester,
    ) async {
      final theme = ThemeData.dark();
      final progress = GamificationProgress.fromHistory([
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: 0.95,
          source: 'video',
        ),
      ]);
      final badge = progress.unlockedBadges.first;

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => BadgeUnlockedDialog.show(
                  context,
                  badge: badge,
                  progress: progress,
                ),
                child: const Text('Open achievement'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open achievement'));
      await tester.pumpAndSettle();

      final sheetMaterial = tester.widget<Material>(
        find
            .ancestor(
              of: find.byType(BadgeUnlockedDialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(sheetMaterial.color, theme.colorScheme.surface);
      expect(
        tester.widget<Text>(find.text('Detail Pencapaian')).style?.color,
        theme.colorScheme.onSurface,
      );
    });

    testWidgets('session completion cards follow the dark theme', (
      tester,
    ) async {
      final theme = ThemeData.dark();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore()),
          ],
          child: MaterialApp(
            theme: theme,
            home: Scaffold(
              body: SessionCompleteSheet(
                displayedPredictions: const ['A'],
                target: '',
                validationCorrect: 0,
                validationTotal: 0,
                validationAccuracy: 0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final learnedCard = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('1 huruf baru dipelajari'),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (learnedCard.decoration! as BoxDecoration).color,
        theme.colorScheme.surfaceContainerLow,
      );
      expect(
        tester
            .widget<Text>(find.text('Lihat seberapa jauh kamu berkembang!'))
            .style
            ?.color,
        theme.colorScheme.onSurface,
      );
      expect(
        tester
            .widget<Text>(find.text('Lihat detail lencana'))
            .style
            ?.color,
        theme.colorScheme.primary,
      );
      final streakIcon = tester.widget<Icon>(
        find.byIcon(Icons.local_fire_department_rounded),
      );
      expect(streakIcon.color, theme.colorScheme.primary);
    });

    testWidgets('renders all 5 badges and progress metrics', (tester) async {
      final items = [
        HistoryItem.fromDetection(
          gesture: 'ABCDE',
          confidence: 0.92,
          source: 'video',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore(items)),
          ],
          child: const MaterialApp(
            home: BadgesPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('Tanda Kecil. Hasil Besar.'), findsOneWidget);
      expect(find.text('2 / 5'), findsOneWidget); // keep_learning + good

      // Badge Titles visible at top
      expect(find.text('Terus Belajar'), findsWidgets);
      expect(find.text('Bagus'), findsOneWidget);
      expect(find.text('Luar Biasa'), findsOneWidget);

      // Status pills
      expect(find.textContaining('Diraih'), findsWidgets);
      expect(find.text('Terkunci'), findsWidgets);
      // Tapping an unlocked badge opens details
      await tester.tap(find.text('Bagus'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Pencapaian'), findsOneWidget);
      expect(find.text('LENCANA TERBUKA'), findsOneWidget);
      expect(find.textContaining('Latihan kecil. Pencapaian besar.'), findsOneWidget);

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      // Scroll down to check remaining badges
      await tester.scrollUntilVisible(
        find.text('Sempurna'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sempurna'), findsOneWidget);

      // Tapping a locked badge shows locked details
      await tester.tap(find.text('Sempurna'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Lencana'), findsOneWidget);
      expect(find.text('LENCANA TERKUNCI'), findsOneWidget);
      expect(find.textContaining('Tantangan Menanti'), findsOneWidget);

      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Mustahil'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Mustahil'), findsOneWidget);
    });

    testWidgets('session completion sheet shows all detected letters without 5-letter limit', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SessionCompleteSheet(
                displayedPredictions: [
                  'S',
                  'A',
                  'Y',
                  'A',
                  'L',
                  'A',
                  'P',
                  'A',
                  'R',
                ],
                target: '',
                validationCorrect: 0,
                validationTotal: 0,
                validationAccuracy: 0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('6 huruf baru dipelajari'), findsOneWidget);
      expect(find.text('+140 XP didapatkan!'), findsOneWidget);
      final wrap = find.byType(Wrap);
      expect(wrap, findsOneWidget);
      final chipLetters = tester
          .widgetList<RichText>(
            find.descendant(of: wrap, matching: find.byType(RichText)),
          )
          .map((widget) => widget.text.toPlainText(includeSemanticsLabels: false))
          .toList();
      expect(chipLetters, ['S', 'A', 'Y', 'A', 'L', 'A', 'P', 'A', 'R']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('session completion sheet never renders dummy K-O letters or fake streak/XP', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SessionCompleteSheet(
                displayedPredictions: [],
                target: '',
                validationCorrect: 0,
                validationTotal: 0,
                validationAccuracy: 0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 huruf baru dipelajari'), findsOneWidget);
      expect(find.text('0 / 24'), findsOneWidget);
      expect(find.text('0 XP didapatkan'), findsOneWidget);
      expect(find.text('Belum ada huruf yang terdeteksi.'), findsOneWidget);
      expect(find.text('Streak 0 hari. Keren!'), findsOneWidget);
      expect(find.text('Total 0 XP · Target harianmu tercapai.'), findsOneWidget);
      expect(find.text('K'), findsNothing);
      expect(find.text('L'), findsNothing);
      expect(find.text('M'), findsNothing);
      expect(find.text('N'), findsNothing);
      expect(find.text('O'), findsNothing);
    });

    testWidgets('session completion sheet calculates dynamic XP for new and repeated letters', (
      tester,
    ) async {
      // Saved history has prior 'A' and current session 'AB' (newest first).
      final items = [
        HistoryItem.fromDetection(
          gesture: 'AB',
          confidence: null,
          source: 'video',
        ),
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: null,
          source: 'video',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore(items)),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SessionCompleteSheet(
                displayedPredictions: ['A', 'B'],
                target: '',
                validationCorrect: 0,
                validationTotal: 0,
                validationAccuracy: 0,
                sessionSaved: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Current session 'AB' adds 1 session (20) + 1 new letter 'B' (20) = 40 XP.
      expect(find.text('+40 XP didapatkan!'), findsOneWidget);
      expect(find.text('Total 80 XP · Target harianmu tercapai.'), findsOneWidget);
      expect(
        find.text('Kemajuan alfabet: 1 → 2 huruf · 8% selesai'),
        findsOneWidget,
      );

      // Repeated letter session with no new letters -> 20 XP only.
      final repeatedItems = [
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: null,
          source: 'video',
        ),
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: null,
          source: 'video',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(
              _FakeHistoryStore(repeatedItems),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SessionCompleteSheet(
                displayedPredictions: ['A'],
                target: '',
                validationCorrect: 0,
                validationTotal: 0,
                validationAccuracy: 0,
                sessionSaved: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('+20 XP didapatkan!'), findsOneWidget);
      expect(find.text('Total 60 XP · Target harianmu tercapai.'), findsOneWidget);
    });
  });

  group('LearningProgressPage UI Tests', () {
    testWidgets('renders alphabet journey, streak, and recent sessions', (
      tester,
    ) async {
      final items = [
        HistoryItem.fromDetection(
          gesture: 'AB',
          confidence: 0.9,
          source: 'video',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore(items)),
          ],
          child: const MaterialApp(
            home: LearningProgressPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Progres Belajar'), findsOneWidget);
      expect(find.text('Perjalanan Alfabetmu'), findsOneWidget);
      expect(find.textContaining('huruf dipelajari'), findsOneWidget);

      // Alphabet pills
      expect(find.text('A'), findsWidgets);
      expect(find.text('B'), findsWidgets);
      expect(find.text('Y'), findsOneWidget);

      // Streak card
      expect(find.textContaining('Streak'), findsWidgets);

      // Scroll to badges section
      await tester.scrollUntilVisible(
        find.text('Lencana Pencapaian'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.textContaining('Lihat semua'));
      await tester.pumpAndSettle();
      expect(find.text('Lencana Pencapaian'), findsOneWidget);
      expect(find.textContaining('Lihat semua'), findsOneWidget);

      // Tapping View all opens BadgesPage
      await tester.tap(find.textContaining('Lihat semua'));
      await tester.pumpAndSettle();
      expect(find.byType(BadgesPage), findsOneWidget);
    });

    testWidgets('renders dynamic per-session XP matching (sessions*20 + letters*20)', (
      tester,
    ) async {
      final items = [
        HistoryItem.fromDetection(
          gesture: 'A',
          confidence: 0.9,
          source: 'video',
        ),
        HistoryItem.fromDetection(
          gesture: 'BC',
          confidence: 0.9,
          source: 'video',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyStoreProvider.overrideWithValue(_FakeHistoryStore(items)),
          ],
          child: const MaterialApp(
            home: LearningProgressPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 2 sessions (40) + 3 unique letters A,B,C (60) = 100 XP total
      expect(find.text('100 XP · 2 sesi'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Sesi Terakhir'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.scrollUntilVisible(
        find.text('+60 XP'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      // Newer 'A' earns 20 + 20 = +40 XP; older 'BC' earns 20 + 40 = +60 XP.
      expect(find.text('+40 XP'), findsOneWidget);
      expect(find.text('+60 XP'), findsOneWidget);
    });
  });

  group('Home to Gamification Navigation Test', () {
    testWidgets('HomePage card opens LearningProgressPage', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MyApp(cameraEnabled: false)),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();

      final gamificationCard = find.text('Progres Belajar & Lencana');
      expect(gamificationCard, findsOneWidget);

      await tester.tap(gamificationCard);
      await tester.pumpAndSettle();

      expect(find.byType(LearningProgressPage), findsOneWidget);
      expect(find.text('Perjalanan Alfabetmu'), findsOneWidget);
    });

    testWidgets('HomePage header badge icon opens LearningProgressPage', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(child: MyApp(cameraEnabled: false)),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final headerBadge = find.byTooltip('Progres Belajar & Lencana');
      expect(headerBadge, findsOneWidget);

      await tester.tap(headerBadge);
      await tester.pumpAndSettle();

      expect(find.byType(LearningProgressPage), findsOneWidget);
      expect(find.text('Perjalanan Alfabetmu'), findsOneWidget);
    });
  });
}
