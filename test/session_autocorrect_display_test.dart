import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_language/models/gamification_progress.dart';
import 'package:sign_language/providers/gamification_provider.dart';
import 'package:sign_language/services/llm_autocorrect_service.dart';
import 'package:sign_language/widgets/session_complete_sheet.dart';

Future<void> showResult(WidgetTester tester, AutocorrectResult result) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gamificationProvider.overrideWithValue(
          GamificationProgress.fromHistory(const []),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SessionCompleteSheet(
            displayedPredictions: result.original.split(''),
            target: '',
            validationCorrect: 0,
            validationTotal: 0,
            validationAccuracy: 0,
            autocorrectFuture: Future.value(result),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const suggestionHeading = 'Saran kata AI (ketuk untuk memilih):';

  testWidgets('shows a correction for the user to select', (tester) async {
    const suggestion = 'SAYA MAKAN BAYAM';
    await showResult(
      tester,
      const AutocorrectResult(
        status: AutocorrectStatus.corrected,
        original: 'SAYAMAKANBAYAE',
        suggestions: [suggestion],
      ),
    );

    expect(find.text(suggestionHeading), findsOneWidget);
    final chip = find.widgetWithText(ChoiceChip, suggestion);
    await tester.ensureVisible(chip);
    expect(tester.widget<ChoiceChip>(chip).selected, isFalse);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
  });

  testWidgets('hides suggestions for valid words and unmatched letters', (
    tester,
  ) async {
    for (final result in [
      const AutocorrectResult(
        status: AutocorrectStatus.alreadyValid,
        original: 'BAYAM',
      ),
      AutocorrectResult.noMatch('XQZPMK'),
    ]) {
      await showResult(tester, result);
      expect(find.text(suggestionHeading), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
    }
  });
}
