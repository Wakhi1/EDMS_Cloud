import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pspf_edms_app/core/theme/app_theme.dart';
import 'package:pspf_edms_app/features/scanning/scan_page_tools.dart';
import 'package:pspf_edms_app/features/scanning/scan_review.dart';

List<int> _pageBytes(int n) {
  final page = img.Image(width: 300, height: 420);
  img.fill(page, color: img.ColorRgb8(255, 255, 255));
  img.fillRect(page, x1: 40, y1: 40 + n * 20, x2: 260, y2: 60 + n * 20, color: img.ColorRgb8(0, 0, 0));
  return encodePage(page).bytes;
}

void main() {
  testWidgets('scan review: rotate, delete, reorder and finish', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    List<PageImage>? finished;
    final name = TextEditingController(text: 'Scan test');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ScanReview(
            initialPages: [for (var i = 0; i < 3; i++) Uint8List.fromList(_pageBytes(i))],
            onScanMore: () async => [Uint8List.fromList(_pageBytes(5))],
            onFinish: (pages) async => finished = pages,
            onBack: () {},
            ocr: false,
            onOcrChanged: (_) {},
            ocrLabel: 'OCR',
            fileName: name,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Use 3 pages'), findsOneWidget);

    // Rotate the page on screen (runs in an isolate via compute).
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Rotate right'));
      await tester.pump();
      for (var i = 0; i < 50 && find.textContaining('Rotating').evaluate().isNotEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await tester.pump();
      }
    });
    await tester.pump();
    final labels = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).whereType<String>().where((s) => s.contains('px') || s.contains('…') || s.contains('apply')).toList();
    expect(find.textContaining('420×300px'), findsOneWidget, reason: '$labels');

    // Scan more appends, delete removes, undo restores.
    await tester.runAsync(() async {
      await tester.tap(find.text('Scan more'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(find.text('Use 4 pages'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete'));
    await tester.pump();
    expect(find.text('Use 3 pages'), findsOneWidget);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(find.text('Use 4 pages'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('Use 4 pages'));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    expect(finished, hasLength(4));
    expect((finished!.first.width, finished!.first.height), (420, 300));
  });

  test('buildPdfLocally makes a PDF', () async {
    final page = encodePage(img.Image(width: 1240, height: 1754));
    final pdf = await buildPdfLocally([page, page], 150);
    expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
  });
}
