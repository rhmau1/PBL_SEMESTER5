import 'badge_item.dart';
import 'history_item.dart';

class GamificationProgress {
  static const int sessionXpBonus = 20;
  static const int uniqueLetterXpBonus = 20;

  static int calculateSessionXp({required int newUniqueLettersCount}) =>
      sessionXpBonus + (newUniqueLettersCount * uniqueLetterXpBonus);

  final int totalAttempts;
  final Set<String> practicedLetters;
  final int streakDays;
  final int totalXp;
  final List<HistoryItem> recentHistory;
  final List<int> recentHistoryXp;
  final List<String> practicedDates;

  const GamificationProgress({
    required this.totalAttempts,
    required this.practicedLetters,
    required this.streakDays,
    required this.totalXp,
    required this.recentHistory,
    this.recentHistoryXp = const [],
    required this.practicedDates,
  });

  const GamificationProgress.empty()
      : totalAttempts = 0,
        practicedLetters = const {},
        streakDays = 0,
        totalXp = 0,
        recentHistory = const [],
        recentHistoryXp = const [],
        practicedDates = const [];

  /// Returns XP earned by the recent session at [index] under
  /// `(sessions * 20) + (uniqueLetters * 20)`.
  int xpForRecentHistoryAt(int index) {
    if (index >= 0 && index < recentHistoryXp.length) {
      return recentHistoryXp[index];
    }
    if (index < 0 || index >= recentHistory.length) return 0;
    final supportedSet = supportedAlphabet.toSet();
    final itemLetters = <String>{};
    for (final char in recentHistory[index].gesture.split('')) {
      final upper = char.toUpperCase();
      if (supportedSet.contains(upper)) {
        itemLetters.add(upper);
      }
    }
    return calculateSessionXp(newUniqueLettersCount: itemLetters.length);
  }

  List<BadgeItem> get unlockedBadges =>
      BadgeItem.allBadges.where((b) => b.isUnlocked(this)).toList();

  List<BadgeItem> get lockedBadges =>
      BadgeItem.allBadges.where((b) => !b.isUnlocked(this)).toList();

  BadgeItem? get nextBadge {
    final locked = lockedBadges;
    return locked.isNotEmpty ? locked.first : null;
  }

  int get unlockedCount => unlockedBadges.length;
  int get totalBadgesCount => BadgeItem.allBadges.length;
  int get totalLetters => 24;

  int get percentageLetters =>
      ((practicedLetters.length / 24) * 100).clamp(0, 100).round();

  bool isLetterPracticed(String letter) =>
      practicedLetters.contains(letter.toUpperCase());

  static const supportedAlphabet = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y',
  ];

  static const lessonGroups = [
    (range: 'A–E', letters: ['A', 'B', 'C', 'D', 'E']),
    (range: 'F–I', letters: ['F', 'G', 'H', 'I']),
    (range: 'K–O', letters: ['K', 'L', 'M', 'N', 'O']),
    (range: 'P–T', letters: ['P', 'Q', 'R', 'S', 'T']),
    (range: 'U–Y', letters: ['U', 'V', 'W', 'X', 'Y']),
  ];

  String get nextLessonRange {
    for (final group in lessonGroups) {
      if (group.letters.any((l) => !practicedLetters.contains(l))) {
        return group.range;
      }
    }
    return 'A–E';
  }

  String get learnedSummaryText {
    if (practicedLetters.isEmpty) return 'Belum ada huruf dipelajari';
    final sorted = practicedLetters.toList()..sort();
    if (sorted.length == 1) return 'Huruf ${sorted.first} dipelajari';
    return 'Huruf ${sorted.first}–${sorted.last} dipelajari';
  }

  factory GamificationProgress.fromHistory(List<HistoryItem> history) {
    if (history.isEmpty) {
      return const GamificationProgress.empty();
    }

    final letters = <String>{};
    final supportedSet = supportedAlphabet.toSet();
    final historyXp = List<int>.filled(history.length, 0);

    // Process oldest-to-newest so each session gets XP only for letters
    // newly learned in that session, matching (sessions * 20) + (letters * 20).
    for (var i = history.length - 1; i >= 0; i--) {
      final item = history[i];
      var newLettersForItem = 0;
      for (final char in item.gesture.split('')) {
        final upper = char.toUpperCase();
        if (supportedSet.contains(upper) && letters.add(upper)) {
          newLettersForItem++;
        }
      }
      historyXp[i] = calculateSessionXp(
        newUniqueLettersCount: newLettersForItem,
      );
    }

    // Extract unique dates sorted descending
    final rawDates = <String>{};
    for (final item in history) {
      if (item.date.isNotEmpty) {
        rawDates.add(item.date);
      }
    }
    final sortedDates = rawDates.toList()..sort((a, b) => b.compareTo(a));

    final streak = _calculateStreak(sortedDates);
    final xp =
        (history.length * sessionXpBonus) +
        (letters.length * uniqueLetterXpBonus);

    return GamificationProgress(
      totalAttempts: history.length,
      practicedLetters: letters,
      streakDays: streak,
      totalXp: xp,
      recentHistory: history.take(5).toList(),
      recentHistoryXp: historyXp.take(5).toList(),
      practicedDates: sortedDates,
    );
  }

  static int _calculateStreak(List<String> sortedDescDates) {
    if (sortedDescDates.isEmpty) return 0;

    final parsedDates = <DateTime>[];
    for (final dateStr in sortedDescDates) {
      try {
        final parts = dateStr.split('-');
        if (parts.length == 3) {
          final year = int.parse(parts[0]);
          final month = int.parse(parts[1]);
          final day = int.parse(parts[2]);
          parsedDates.add(DateTime(year, month, day));
        }
      } catch (_) {
        // Skip unparseable date formats
      }
    }

    if (parsedDates.isEmpty) return sortedDescDates.length;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final mostRecent = parsedDates.first;
    // Streak is active if most recent is today or yesterday
    if (mostRecent.isBefore(yesterday)) {
      return 0;
    }

    var streak = 1;
    var current = mostRecent;

    for (var i = 1; i < parsedDates.length; i++) {
      final prev = parsedDates[i];
      final difference = current.difference(prev).inDays;
      if (difference == 1) {
        streak++;
        current = prev;
      } else if (difference == 0) {
        // Same day, continue
        continue;
      } else {
        break;
      }
    }

    return streak;
  }
}
