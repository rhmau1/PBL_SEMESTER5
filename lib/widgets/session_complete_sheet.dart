import 'package:sign_language/widgets/localized_material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/badge_item.dart';
import '../models/gamification_progress.dart';
import '../pages/learning_progress_page.dart';
import '../providers/gamification_provider.dart';
import '../services/llm_autocorrect_service.dart';
import 'badge_svg_icon.dart';
import 'badge_unlocked_dialog.dart';

const _blue = Color(0xFF2864F0);

class SessionCompleteSheet extends ConsumerStatefulWidget {
  const SessionCompleteSheet({
    super.key,
    required this.displayedPredictions,
    required this.target,
    required this.validationCorrect,
    required this.validationTotal,
    required this.validationAccuracy,
    this.savedVideoPath,
    this.autocorrectFuture,
    this.sessionSaved = false,
    this.onContinue,
    this.onViewProgress,
  });

  final List<String> displayedPredictions;
  final String target;
  final int validationCorrect;
  final int validationTotal;
  final double validationAccuracy;
  final String? savedVideoPath;
  final Future<AutocorrectResult>? autocorrectFuture;
  final bool sessionSaved;
  final VoidCallback? onContinue;
  final VoidCallback? onViewProgress;

  @override
  ConsumerState<SessionCompleteSheet> createState() =>
      _SessionCompleteSheetState();
}

class _SessionCompleteSheetState extends ConsumerState<SessionCompleteSheet> {
  late String _activeSequence;

  @override
  void initState() {
    super.initState();
    _activeSequence = widget.displayedPredictions.join();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final progress = ref.watch(gamificationProvider);
    final isTargetMode = widget.target.isNotEmpty;

    // Detect unique supported letters from this session (A..Y excluding J, Z)
    final supportedSet = GamificationProgress.supportedAlphabet.toSet();
    final detectedLetters = widget.displayedPredictions
        .map((s) => s.trim().toUpperCase())
        .where((s) => s.isNotEmpty)
        .toList();
    final sessionUniqueLetters = detectedLetters
        .where(supportedSet.contains)
        .toSet()
        .toList();

    // Display only actually detected letters (never fabricate dummy letters).
    final lettersToShow = detectedLetters;
    final learnedSessionCount = sessionUniqueLetters.length;
    final hasDetections = lettersToShow.isNotEmpty;

    final sessionIncludedInProgress =
        widget.sessionSaved &&
        progress.recentHistory.isNotEmpty &&
        progress.recentHistory.first.source == 'video' &&
        progress.recentHistory.first.gesture ==
            widget.displayedPredictions.join();

    final sessionXp = !hasDetections
        ? 0
        : sessionIncludedInProgress
        ? progress.xpForRecentHistoryAt(0)
        : GamificationProgress.calculateSessionXp(
            newUniqueLettersCount: sessionUniqueLetters
                .where((l) => !progress.practicedLetters.contains(l))
                .length,
          );

    // Letter progress text based on 24 letters
    final currentTotalLearned = progress.practicedLetters.length;
    final displayTotalLearned =
        currentTotalLearned > 0 ? currentTotalLearned : learnedSessionCount;
    final newSessionLettersCount = sessionIncludedInProgress
        ? ((sessionXp - GamificationProgress.sessionXpBonus) ~/
                  GamificationProgress.uniqueLetterXpBonus)
              .clamp(0, 24)
        : sessionUniqueLetters
              .where((l) => !progress.practicedLetters.contains(l))
              .length;
    final prevLettersCount = sessionIncludedInProgress
        ? (displayTotalLearned - newSessionLettersCount).clamp(0, 24)
        : currentTotalLearned;
    final progressPercentage = progress.percentageLetters > 0
        ? progress.percentageLetters
        : ((learnedSessionCount / 24) * 100).round();

    // Badge to feature in card
    final unlockedBadges = progress.unlockedBadges;
    final badgeToFeature = unlockedBadges.isNotEmpty
        ? unlockedBadges.last
        : (progress.nextBadge ?? BadgeItem.allBadges.first);
    final isBadgeUnlocked = badgeToFeature.isUnlocked(progress);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Bar: Close 'X' and Title
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDarkMode
                        ? colors.surfaceContainerHighest
                        : const Color(0xFFF1F4F9),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDarkMode
                          ? colors.outlineVariant
                          : const Color(0xFFE8EDF5),
                    ),
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.close_rounded,
                      color: colors.onSurface,
                      size: 20,
                    ),
                    tooltip: translateAppText(
                      'Tutup',
                      appLanguageCode(context),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Sesi Selesai',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 36), // Balance close button
              ],
            ),
            const SizedBox(height: 16),

            // Green Check Circle
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isDarkMode
                    ? const Color(0xFF103528)
                    : const Color(0xFFE3F8EF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                color: isDarkMode
                    ? const Color(0xFF6FE3B9)
                    : const Color(0xFF10AD7E),
                size: 30,
              ),
            ),
            const SizedBox(height: 12),

            // Main Heading
            Text(
              'Lihat seberapa jauh kamu berkembang!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurface,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isTargetMode
                  ? 'Target: Huruf ${widget.target}'
                  : 'Sesi latihan huruf selesai',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSurfaceVariant,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 16),

            // Clean XP Banner (replaces quiz answers and time)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: isDarkMode
                    ? colors.primaryContainer
                    : const Color(0xFFEAF0FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    color: isDarkMode ? colors.onPrimaryContainer : _blue,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    hasDetections
                        ? '+$sessionXp XP didapatkan!'
                        : '0 XP didapatkan',
                    style: TextStyle(
                      color: isDarkMode ? colors.onPrimaryContainer : _blue,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card: Letters Learned (24 letters curriculum)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? colors.surfaceContainerLow : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDarkMode
                      ? colors.outlineVariant
                      : const Color(0xFFE8EDF5),
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x080E2343),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$learnedSessionCount huruf baru dipelajari',
                        style: TextStyle(
                          color: colors.onSurface,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? colors.primaryContainer
                              : const Color(0xFFEAF0FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$displayTotalLearned / 24',
                          style: TextStyle(
                            color: isDarkMode
                                ? colors.onPrimaryContainer
                                : _blue,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Letter Chips (all detected letters in order, wrapping cleanly)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      Widget buildChip(String letter, {double? width}) {
                        return Container(
                          width: width,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? colors.primaryContainer
                                : const Color(0xFFEAF0FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            letter,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isDarkMode
                                  ? colors.onPrimaryContainer
                                  : _blue,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        );
                      }

                      if (lettersToShow.isEmpty) {
                        return Text(
                          'Belum ada huruf yang terdeteksi.',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        );
                      }
                      if (lettersToShow.length <= 5) {
                        return Row(
                          children: [
                            for (var i = 0; i < lettersToShow.length; i++)
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 3,
                                  ),
                                  child: buildChip(lettersToShow[i]),
                                ),
                              ),
                          ],
                        );
                      }
                      const spacing = 6.0;
                      const columns = 5;
                      final chipWidth =
                          ((constraints.maxWidth - spacing * (columns - 1)) /
                                  columns)
                              .clamp(36.0, double.infinity);
                      return Wrap(
                        spacing: spacing,
                        runSpacing: spacing,
                        children: [
                          for (final letter in lettersToShow)
                            buildChip(letter, width: chipWidth),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (displayTotalLearned / 24).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: isDarkMode
                          ? colors.surfaceContainerHighest
                          : const Color(0xFFDCE6F5),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDarkMode ? colors.primary : _blue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kemajuan alfabet: $prevLettersCount → $displayTotalLearned huruf · $progressPercentage% selesai',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Card: Featured Badge Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode
                    ? colors.surfaceContainerLow
                    : const Color(0xFFFAF6FE),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDarkMode
                      ? colors.outlineVariant
                      : const Color(0xFFE2D6F7),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isBadgeUnlocked ? 'LENCANA BARU DIRAIH' : 'LENCANA BERIKUTNYA',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      BadgeSvgIcon(
                        badge: badgeToFeature,
                        size: 54,
                        isUnlocked: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              badgeToFeature.title,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              badgeToFeature.requirement,
                              style: TextStyle(
                                color: colors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            InkWell(
                              onTap: () {
                                Navigator.pop(context);
                                BadgeUnlockedDialog.show(
                                  context,
                                  badge: badgeToFeature,
                                  progress: progress,
                                  isNewUnlock: isBadgeUnlocked,
                                  onContinueLearning: widget.onContinue,
                                );
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isBadgeUnlocked
                                        ? 'Lihat lencana barumu'
                                        : 'Lihat detail lencana',
                                    style: TextStyle(
                                      color: isDarkMode ? colors.primary : _blue,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: isDarkMode ? colors.primary : _blue,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Card: Streak Row
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDarkMode ? colors.surfaceContainerLow : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDarkMode
                      ? colors.outlineVariant
                      : const Color(0xFFE8EDF5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: isDarkMode ? colors.primary : _blue,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Streak ${progress.streakDays} hari. Keren!',
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Total ${progress.totalXp} XP · Target harianmu tercapai.',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Autocorrect Results Section (if LLM returned suggestions)
            if (widget.autocorrectFuture != null)
              FutureBuilder<AutocorrectResult>(
                future: widget.autocorrectFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _blue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Memeriksa saran kata via AI...',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final result = snapshot.data;
                  if (result == null || !result.hasSuggestions) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDarkMode
                          ? colors.surfaceContainerLow
                          : const Color(0xFFF0F5FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isDarkMode
                            ? colors.outlineVariant
                            : const Color(0xFFD6E4FF),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Saran kata AI (ketuk untuk memilih):',
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final word in result.suggestions)
                              ChoiceChip(
                                label: Text(word),
                                selected: _activeSequence == word,
                                selectedColor: _blue,
                                backgroundColor: isDarkMode
                                    ? colors.surfaceContainerHighest
                                    : Colors.white,
                                side: BorderSide(
                                  color: isDarkMode
                                      ? colors.outlineVariant
                                      : const Color(0xFFD6E4FF),
                                ),
                                labelStyle: TextStyle(
                                  color: _activeSequence == word
                                      ? Colors.white
                                      : (isDarkMode
                                          ? colors.onPrimaryContainer
                                          : _blue),
                                  fontWeight: FontWeight.w800,
                                ),
                                onSelected: (_) {
                                  setState(() {
                                    _activeSequence = _activeSequence == word
                                        ? widget.displayedPredictions.join()
                                        : word;
                                  });
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),

            const SizedBox(height: 16),

            // Primary Continue Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onContinue?.call();
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Lanjut latihan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Secondary View Progress Link
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: isDarkMode ? colors.primary : _blue,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  if (widget.onViewProgress != null) {
                    widget.onViewProgress!();
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LearningProgressPage(
                          onContinueLearning: widget.onContinue,
                        ),
                      ),
                    );
                  }
                },
                child: const Text(
                  'Lihat progres belajar',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
