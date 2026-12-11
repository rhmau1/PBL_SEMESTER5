import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_language/models/history_item.dart';
import 'package:sign_language/pages/history_page.dart';
import 'package:sign_language/providers/history_provider.dart';
import 'package:sign_language/services/database_helper.dart';

class _HistoryStore implements HistoryStore {
  final List<HistoryItem> rows = [
    HistoryItem.fromDetection(
      gesture: 'ABC',
      confidence: 0.95,
      source: 'video',
      videoPath: '/recordings/session.mp4',
    ).copyWith(id: 1),
  ];
  bool failDeletes = false;

  @override
  Future<List<HistoryItem>> getAllHistory() async => List.of(rows);

  @override
  Future<HistoryItem> insertHistory(HistoryItem item) async {
    rows.add(item);
    return item;
  }

  @override
  Future<int> deleteHistory(int id) async {
    if (failDeletes) throw StateError('disk error');
    rows.removeWhere((item) => item.id == id);
    return 1;
  }

  @override
  Future<int> deleteAllHistory() async {
    if (failDeletes) throw StateError('disk error');
    final count = rows.length;
    rows.clear();
    return count;
  }
}

Future<void> _showHistory(
  WidgetTester tester,
  _HistoryStore store, {
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [historyStoreProvider.overrideWithValue(store)],
      child: MaterialApp(theme: theme, home: const HistoryPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('history shows full sequence, source, score and detail', (
    tester,
  ) async {
    await _showHistory(tester, _HistoryStore());
    expect(find.text('ABC'), findsOneWidget);
    expect(find.textContaining('Latihan bebas'), findsOneWidget);
    expect(find.text('Model C'), findsOneWidget);
    expect(find.textContaining('Keyakinan model: 95.0%'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
    await tester.tap(find.text('ABC'));
    await tester.pumpAndSettle();
    expect(find.text('Rata-rata keyakinan huruf: 95.0%'), findsOneWidget);
    expect(find.text('Model Deteksi'), findsOneWidget);
    expect(find.text('Model C'), findsWidgets);
    expect(find.text('/recordings/session.mp4'), findsOneWidget);
  });

  testWidgets('history detail sheet uses dark theme surfaces and text', (
    tester,
  ) async {
    final theme = ThemeData.dark();
    await _showHistory(tester, _HistoryStore(), theme: theme);
    await tester.tap(find.text('ABC'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<SelectableText>(find.byType(SelectableText).first)
          .style
          ?.color,
      theme.colorScheme.onSurface,
    );
    expect(
      tester.widget<Text>(find.text('Sumber Media')).style?.color,
      theme.colorScheme.onSurfaceVariant,
    );
    expect(
      find.byWidgetPredicate((widget) {
        if (widget is! Container) return false;
        final decoration = widget.decoration;
        return decoration is BoxDecoration &&
            decoration.color == theme.colorScheme.surfaceContainerLow;
      }),
      findsWidgets,
    );
  });

  testWidgets('history category chips filter camera and upload results', (
    tester,
  ) async {
    final store = _HistoryStore()
      ..rows.addAll([
        HistoryItem.fromDetection(
          gesture: 'PHOTO',
          confidence: 0.82,
          source: 'photo',
        ).copyWith(id: 2),
        HistoryItem.fromDetection(
          gesture: 'UPLOAD',
          confidence: 0.91,
          source: 'upload',
        ).copyWith(id: 3),
      ]);
    await _showHistory(tester, store);

    await tester.tap(find.text('Kamera'));
    await tester.pumpAndSettle();
    expect(find.text('ABC'), findsOneWidget);
    expect(find.text('PHOTO'), findsOneWidget);
    expect(find.text('UPLOAD'), findsNothing);

    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.text('UPLOAD'), findsOneWidget);
    expect(find.text('ABC'), findsNothing);
    expect(find.text('PHOTO'), findsNothing);
  });

  testWidgets('empty camera and upload filters explain no detections yet', (
    tester,
  ) async {
    final store = _HistoryStore();
    await _showHistory(tester, store);

    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada deteksi upload'), findsOneWidget);
    expect(find.textContaining('gambar yang diunggah'), findsOneWidget);

    final uploadOnlyStore = _HistoryStore()
      ..rows.clear()
      ..rows.add(
        HistoryItem.fromDetection(
          gesture: 'UPLOAD',
          confidence: 0.9,
          source: 'upload',
        ).copyWith(id: 2),
      );
    await _showHistory(tester, uploadOnlyStore);
    await tester.tap(find.text('Kamera'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada deteksi kamera'), findsOneWidget);
    expect(find.textContaining('mode Foto atau Video'), findsOneWidget);
  });

  testWidgets('delete confirmation waits for persistence before success', (
    tester,
  ) async {
    final store = _HistoryStore();
    await _showHistory(tester, store);
    await tester.tap(find.byTooltip('Hapus riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(store.rows, isEmpty);
    expect(find.text('Riwayat telah dihapus'), findsOneWidget);
    expect(find.text('Belum ada riwayat deteksi'), findsOneWidget);
  });

  testWidgets('failed delete keeps record and displays no success message', (
    tester,
  ) async {
    final store = _HistoryStore()..failDeletes = true;
    await _showHistory(tester, store);
    await tester.tap(find.byTooltip('Hapus semua riwayat'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(store.rows.single.gesture, 'ABC');
    expect(find.text('Riwayat gagal dihapus. Coba lagi.'), findsOneWidget);
    expect(find.text('Semua riwayat telah dihapus'), findsNothing);
  });
}
