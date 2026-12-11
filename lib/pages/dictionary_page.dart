import 'package:sign_language/widgets/localized_material.dart';

import '../screens/sign_guide_screen.dart';
import 'guide_page.dart';

class DictionaryPage extends StatelessWidget {
  const DictionaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0,
        title: Text(
          'Kamus Isyarat',
          style: TextStyle(
            color: colors.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            tooltip: translateAppText(
              'Panduan Penggunaan',
              appLanguageCode(context),
            ),
            icon: Icon(Icons.help_outline_rounded, color: colors.primary),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GuidePage()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: const SafeArea(child: SignGuideScreen()),
    );
  }
}
