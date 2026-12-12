import 'package:sign_language/widgets/localized_material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/badge_item.dart';
import '../providers/gamification_provider.dart';
import '../widgets/badge_svg_icon.dart';
import '../widgets/badge_unlocked_dialog.dart';

class BadgesPage extends ConsumerWidget {
  const BadgesPage({super.key, this.onContinueLearning});

  final VoidCallback? onContinueLearning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final progress = ref.watch(gamificationProvider);
    final seenNotifier = ref.watch(seenBadgesProvider.notifier);
    final seenBadges = ref.watch(seenBadgesProvider);

    final unlockedCount = progress.unlockedCount;
    final totalBadges = progress.totalBadgesCount;
    final remainingCount = totalBadges - unlockedCount;
    final progressRatio = (unlockedCount / totalBadges).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Navigator.canPop(context)
            ? Container(
                margin: const EdgeInsets.only(left: 12),
                child: IconButton(
                  icon: Icon(Icons.arrow_back_rounded, color: colors.onSurface),
                  tooltip: translateAppText(
                    'Kembali',
                    appLanguageCode(context),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              )
            : null,
        title: Text(
          'Lencana Saya',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: colors.outlineVariant),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                children: [
                  // Header Title & Counter Badge
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          'Tanda Kecil. Hasil Besar.',
                          style: TextStyle(
                            color: colors.onSurface,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '$unlockedCount / $totalBadges',
                          style: TextStyle(
                            color: colors.onPrimaryContainer,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'Kenali kawan belajarmu. Setiap lencana merayakan satu langkah maju.',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Progress Bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progressRatio,
                      minHeight: 6,
                      backgroundColor: colors.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Progress Summary
                  Text(
                    remainingCount > 0
                        ? '$unlockedCount diraih · $remainingCount petualangan menanti'
                        : 'Semua $unlockedCount lencana terbuka! Pencapaian luar biasa!',
                    style: TextStyle(
                      color: colors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Badges List
                  for (final badge in BadgeItem.allBadges) ...[
                    _BadgeListCard(
                      badge: badge,
                      isUnlocked: badge.isUnlocked(progress),
                      isNew: badge.isUnlocked(progress) &&
                          !seenBadges.contains(badge.id),
                      progressText: badge.progressText(progress),
                      onTap: () {
                        seenNotifier.markBadgeSeen(badge.id);
                        BadgeUnlockedDialog.show(
                          context,
                          badge: badge,
                          progress: progress,
                          onContinueLearning: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                            onContinueLearning?.call();
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                  ],

                  const SizedBox(height: 12),
                  // Footnote
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.favorite_outline_rounded,
                        color: colors.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Santai saja. Setiap latihan kecil sangat berarti.',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Bottom Sticky Button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17),
                    ),
                  ),
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                    onContinueLearning?.call();
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Terus Belajar · Huruf ${progress.nextLessonRange}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeListCard extends StatelessWidget {
  const _BadgeListCard({
    required this.badge,
    required this.isUnlocked,
    required this.isNew,
    required this.progressText,
    required this.onTap,
  });

  final BadgeItem badge;
  final bool isUnlocked;
  final bool isNew;
  final String progressText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    // If it's unlocked and new (e.g. Excellent in the screenshot), give it soft lavender background
    final highlight = isUnlocked && isNew;

    return Material(
      color: highlight ? colors.secondaryContainer : colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: highlight ? colors.outline : colors.outlineVariant,
              width: highlight ? 1.5 : 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A0E2343),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Badge SVG Illustration
              BadgeSvgIcon(
                badge: badge,
                size: 58,
                isUnlocked: isUnlocked,
              ),
              const SizedBox(width: 14),

              // Title and Requirements
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badge.title,
                      style: TextStyle(
                        color: isUnlocked
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      badge.requirement,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      progressText,
                      style: TextStyle(
                        color: isUnlocked
                            ? (isDarkMode
                                ? const Color(0xFF6FE3B9)
                                : const Color(0xFF00A879))
                            : colors.onSurfaceVariant,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Status Pill
              _StatusPill(
                isUnlocked: isUnlocked,
                isNew: isNew,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.isUnlocked,
    required this.isNew,
  });

  final bool isUnlocked;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    if (!isUnlocked) {
      final mutedFg =
          isDarkMode ? colors.onSurfaceVariant : const Color(0xFF7585A2);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDarkMode
              ? colors.surfaceContainerHighest
              : const Color(0xFFF1F4F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 13, color: mutedFg),
            const SizedBox(width: 4),
            Text(
              'Terkunci',
              style: TextStyle(
                color: mutedFg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (isNew) {
      final purpleFg =
          isDarkMode ? const Color(0xFFD6B4FF) : const Color(0xFF7D3EC0);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color:
              isDarkMode ? const Color(0xFF2D1E47) : const Color(0xFFEFE6FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 13, color: purpleFg),
            const SizedBox(width: 4),
            Text(
              'Diraih · Baru',
              style: TextStyle(
                color: purpleFg,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    final greenFg =
        isDarkMode ? const Color(0xFF6FE3B9) : const Color(0xFF00A879);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF103528) : const Color(0xFFE8F8EE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_rounded, size: 13, color: greenFg),
          const SizedBox(width: 4),
          Text(
            'Diraih',
            style: TextStyle(
              color: greenFg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
