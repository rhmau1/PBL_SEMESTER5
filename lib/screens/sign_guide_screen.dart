import 'package:sign_language/widgets/localized_material.dart';

import '../models/sign_guide_item.dart';

class SignGuideScreen extends StatelessWidget {
  const SignGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomScrollView(
      key: const PageStorageKey('sign-guide'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    'KAMUS ISYARAT ASL',
                    style: TextStyle(
                      color: colors.onPrimaryContainer,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Rumus Sign Language',
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pilih huruf untuk melihat cara membentuk ejaan jari ASL secara presisi.',
                  style: TextStyle(color: colors.onSurfaceVariant, height: 1.5),
                ),
                const SizedBox(height: 18),
                const _MotionNotice(),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          sliver: SliverGrid.builder(
            itemCount: signGuideItems.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 112,
              mainAxisExtent: 142,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final item = signGuideItems[index];
              return _LetterCard(item: item);
            },
          ),
        ),
      ],
    );
  }
}

class _MotionNotice extends StatelessWidget {
  const _MotionNotice();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120E2343),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFFFC42E),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.lightbulb_rounded,
                color: Color(0xFF172642),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Catatan gestur dinamis',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Huruf J dan Z memakai gerakan, sehingga belum dinilai oleh model gambar statis.',
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.item});

  final SignGuideItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Material(
      key: ValueKey('dictionary-letter-${item.letter}'),
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showDetail(context),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: item.imageAsset == null
                          ? Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isDarkMode
                                    ? const Color(0xFF2E2412)
                                    : const Color(0xFFFFF8E9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                item.letter,
                                style: TextStyle(
                                  color: isDarkMode
                                      ? const Color(0xFFFFD580)
                                      : const Color(0xFF9A4D12),
                                  fontSize: 40,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                item.imageAsset!,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: item.requiresMotion
                              ? const Color(0xFFFFC42E)
                              : const Color(0xB8172642),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item.requiresMotion ? 'GERAKAN' : 'ASL',
                          style: TextStyle(
                            color: item.requiresMotion
                                ? const Color(0xFF172642)
                                : Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  item.letter,
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDetail(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (context) {
        final colors = Theme.of(context).colorScheme;
        final isDarkMode = Theme.of(context).brightness == Brightness.dark;
        return SingleChildScrollView(
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _DetailBadge(
                        text: 'PANDUAN ASL',
                        background: isDarkMode
                            ? colors.primaryContainer
                            : const Color(0xFFEAF0FF),
                        foreground: isDarkMode
                            ? colors.onPrimaryContainer
                            : const Color(0xFF2864F0),
                      ),
                      const SizedBox(width: 8),
                      _DetailBadge(
                        text: item.requiresMotion ? 'Gerakan' : 'Huruf statis',
                        background: item.requiresMotion
                            ? (isDarkMode
                                  ? const Color(0xFF3A2D12)
                                  : const Color(0xFFFFF1D6))
                            : (isDarkMode
                                  ? const Color(0xFF103528)
                                  : const Color(0xFFE3F8EF)),
                        foreground: item.requiresMotion
                            ? (isDarkMode
                                  ? const Color(0xFFFFD580)
                                  : const Color(0xFF92610A))
                            : (isDarkMode
                                  ? const Color(0xFF6FE3B9)
                                  : const Color(0xFF00A879)),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: translateAppText(
                          'Tutup',
                          appLanguageCode(context),
                        ),
                        onPressed: () => Navigator.pop(context),
                        style: IconButton.styleFrom(
                          backgroundColor: isDarkMode
                              ? colors.surfaceContainerHighest
                              : Colors.white,
                          foregroundColor: colors.onSurfaceVariant,
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (item.imageAsset != null)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? colors.surfaceContainerLow
                            : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: isDarkMode
                            ? Border.all(color: colors.outlineVariant)
                            : null,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x140E2343),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          item.imageAsset!,
                          width: double.infinity,
                          height: 240,
                          fit: BoxFit.cover,
                        ),
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      height: 200,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? const Color(0xFF2E2412)
                            : const Color(0xFFFFF8E9),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Text(
                        '${item.letter} · membutuhkan gerakan',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDarkMode
                              ? const Color(0xFFFFD580)
                              : const Color(0xFF9A4D12),
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    decoration: BoxDecoration(
                      color: isDarkMode
                          ? colors.surfaceContainerLow
                          : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDarkMode
                            ? colors.outlineVariant
                            : const Color(0xFFE5EBF4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isDarkMode
                                    ? colors.primaryContainer
                                    : const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Text(
                                item.letter,
                                style: TextStyle(
                                  color: isDarkMode
                                      ? colors.onPrimaryContainer
                                      : const Color(0xFF2864F0),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bentuk tangan huruf ${item.letter}',
                                    style: TextStyle(
                                      color: colors.onSurface,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'American Sign Language (ASL)',
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? colors.primary
                                          : const Color(0xFF2864F0),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          item.instruction,
                          style: TextStyle(
                            color: isDarkMode
                                ? colors.onSurfaceVariant
                                : const Color(0xFF52627D),
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),
                        if (item.requiresMotion) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Model saat ini tidak mengenali huruf ini.',
                            style: TextStyle(
                              color: isDarkMode
                                  ? const Color(0xFFFFD580)
                                  : const Color(0xFF9A4D12),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: isDarkMode
                            ? colors.primaryContainer
                            : const Color(0xFFEAF0FF),
                        foregroundColor: isDarkMode
                            ? colors.onPrimaryContainer
                            : const Color(0xFF2864F0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text('Paham'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DetailBadge extends StatelessWidget {
  const _DetailBadge({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
