import 'package:sign_language/widgets/localized_material.dart';

import 'guide_page.dart';
import 'learning_progress_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onNavigate,
    required this.onUploadTap,
    required this.languageCode,
    required this.onLanguageChanged,
    required this.onThemeChanged,
    this.onOpenGuide,
  });

  final ValueChanged<int> onNavigate;
  final VoidCallback onUploadTap;
  final String languageCode;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback? onOpenGuide;

  static const _blue = Color(0xFF2864F0);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ink = colors.onSurface;
    final muted = colors.onSurfaceVariant;
    final accentBlue = isDarkMode ? colors.primary : _blue;
    final containerIconBlue = isDarkMode ? colors.onPrimaryContainer : _blue;
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _HomeHeader(
              onOpenGuide: () => _openGuide(context),
              onOpenProgress: () => _openProgress(context),
              languageCode: languageCode,
              onLanguageChanged: onLanguageChanged,
              isDarkMode: isDarkMode,
              onThemeChanged: onThemeChanged,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  _WelcomeBanner(blue: _blue),
                  const SizedBox(height: 18),
                  Text(
                    'Mau mulai dari mana?',
                    style: TextStyle(
                      color: ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _PrimaryAction(
                    onTap: () => onNavigate(1),
                    ink: ink,
                    blue: accentBlue,
                    iconColor: containerIconBlue,
                    muted: muted,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _ShortcutCard(
                          icon: Icons.menu_book_rounded,
                          title: 'Kamus Isyarat',
                          subtitle: 'Temukan gerakan baru',
                          onTap: () => onNavigate(2),
                          ink: ink,
                          blue: accentBlue,
                          muted: muted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ShortcutCard(
                          icon: Icons.history_rounded,
                          title: 'Riwayat Deteksi',
                          subtitle: 'Lihat deteksi sebelumnya',
                          onTap: () => onNavigate(3),
                          ink: ink,
                          blue: accentBlue,
                          muted: muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _ImageAction(
                    onTap: onUploadTap,
                    ink: ink,
                    blue: accentBlue,
                    iconColor: containerIconBlue,
                    muted: muted,
                  ),
                  const SizedBox(height: 12),
                  _GamificationAction(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LearningProgressPage(
                          onContinueLearning: () => onNavigate(1),
                        ),
                      ),
                    ),
                    ink: ink,
                    blue: accentBlue,
                    iconColor: containerIconBlue,
                    muted: muted,
                  ),
                  const SizedBox(height: 12),
                  _GuideAction(
                    onTap: () => _openGuide(context),
                    ink: ink,
                    blue: accentBlue,
                    iconColor: containerIconBlue,
                    muted: muted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openProgress(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            LearningProgressPage(onContinueLearning: () => onNavigate(1)),
      ),
    );
  }

  void _openGuide(BuildContext context) {
    if (onOpenGuide != null) {
      onOpenGuide!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => GuidePage(onNavigate: onNavigate)),
      );
    }
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.onOpenGuide,
    required this.onOpenProgress,
    required this.languageCode,
    required this.onLanguageChanged,
    required this.isDarkMode,
    required this.onThemeChanged,
  });

  final VoidCallback onOpenGuide;
  final VoidCallback onOpenProgress;
  final String languageCode;
  final ValueChanged<String> onLanguageChanged;
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LatihIsyarat',
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Belajar isyarat, bangun koneksi.',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: translateAppText(
                  'Progres Belajar & Lencana',
                  languageCode,
                ),
                onPressed: onOpenProgress,
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.military_tech_rounded,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  ),
                ),
              ),
              IconButton(
                tooltip: translateAppText('Panduan Penggunaan', languageCode),
                onPressed: onOpenGuide,
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.help_outline_rounded,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('theme-switch'),
                tooltip: translateAppText(
                  isDarkMode
                      ? 'Beralih ke tema terang'
                      : 'Beralih ke tema gelap',
                  languageCode,
                ),
                onPressed: () => onThemeChanged(!isDarkMode),
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    color: colors.onPrimaryContainer,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Row(
              key: const ValueKey('language-switch'),
              mainAxisSize: MainAxisSize.min,
              children: [
                _LanguageFlagButton(
                  key: const ValueKey('language-id'),
                  label: 'Bahasa Indonesia',
                  selected: languageCode == 'id',
                  onPressed: () => onLanguageChanged('id'),
                  flag: const _IndonesianFlag(),
                ),
                const SizedBox(width: 8),
                _LanguageFlagButton(
                  key: const ValueKey('language-en'),
                  label: 'English',
                  selected: languageCode == 'en',
                  onPressed: () => onLanguageChanged('en'),
                  flag: const _UnitedStatesFlag(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageFlagButton extends StatelessWidget {
  const _LanguageFlagButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    required this.flag,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final Widget flag;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? colors.primary : Colors.transparent,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(10),
            color: selected ? colors.primaryContainer : Colors.transparent,
          ),
          child: ClipRRect(borderRadius: BorderRadius.circular(3), child: flag),
        ),
      ),
    );
  }
}

class _IndonesianFlag extends StatelessWidget {
  const _IndonesianFlag();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 28,
      height: 18,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.fromBorderSide(
            BorderSide(color: Color(0xFFB8C2D3), width: 0.6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: ColoredBox(color: Color(0xFFFF0000))),
            Expanded(child: ColoredBox(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _UnitedStatesFlag extends StatelessWidget {
  const _UnitedStatesFlag();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 28,
      height: 18,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.fromBorderSide(
            const BorderSide(color: Color(0xFFB8C2D3), width: 0.6),
          ),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(
                13,
                (index) => Expanded(
                  child: ColoredBox(
                    color: index.isEven
                        ? const Color(0xFFB22234)
                        : Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              width: 12,
              height: 10,
              child: ColoredBox(
                color: const Color(0xFF3C3B6E),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(
                    3,
                    (_) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(
                        3,
                        (_) => const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox(width: 1.2, height: 1.2),
                        ),
                      ),
                    ),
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

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.blue});

  final Color blue;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 160),
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3475FF), Color(0xFF2059E8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: blue.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'SETIAP GERAKAN PUNYA ARTI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFFDCE7FF),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 11),
                const Text(
                  'Mulai bicara\ndengan tangan.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Satu isyarat, satu langkah lebih dekat.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              width: 104,
              height: 116,
              child: Image.asset(
                'assets/signs/a.png',
                fit: BoxFit.cover,
                semanticLabel: 'Contoh isyarat huruf A',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.onTap,
    required this.ink,
    required this.blue,
    required this.iconColor,
    required this.muted,
  });

  final VoidCallback onTap;
  final Color ink;
  final Color blue;
  final Color iconColor;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.center_focus_strong_rounded,
                  color: iconColor,
                  size: 29,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deteksi Kamera',
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Gunakan kamera untuk mengenali gerakan',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: blue, size: 23),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.ink,
    required this.blue,
    required this.muted,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color ink;
  final Color blue;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 130,
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: blue, size: 27),
                const Spacer(),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: muted, fontSize: 11, height: 1.35),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ImageAction extends StatelessWidget {
  const _ImageAction({
    required this.onTap,
    required this.ink,
    required this.blue,
    required this.iconColor,
    this.muted = const Color(0xFF7585A2),
  });

  final VoidCallback onTap;
  final Color ink;
  final Color blue;
  final Color iconColor;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.add_photo_alternate_outlined,
                  color: iconColor,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Deteksi dari upload',
                      style: TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Unggah foto tangan dari galeri',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: blue, size: 23),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideAction extends StatelessWidget {
  const _GuideAction({
    required this.onTap,
    required this.ink,
    required this.blue,
    required this.iconColor,
    required this.muted,
  });

  final VoidCallback onTap;
  final Color ink;
  final Color blue;
  final Color iconColor;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.auto_stories_rounded, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panduan Penggunaan',
                      style: TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Fitur deteksi, 24 huruf, dan tips akurasi',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: blue, size: 23),
            ],
          ),
        ),
      ),
    );
  }
}

class _GamificationAction extends StatelessWidget {
  const _GamificationAction({
    required this.onTap,
    required this.ink,
    required this.blue,
    required this.iconColor,
    required this.muted,
  });

  final VoidCallback onTap;
  final Color ink;
  final Color blue;
  final Color iconColor;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.military_tech_rounded, color: iconColor, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progres Belajar & Lencana',
                      style: TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Streak latihan, huruf dicoba, & 5 lencana',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: blue, size: 23),
            ],
          ),
        ),
      ),
    );
  }
}
