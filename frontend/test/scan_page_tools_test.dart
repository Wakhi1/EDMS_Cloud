import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pspf_edms_app/features/scanning/scan_page_tools.dart';

/// A white "page" with dark horizontal text-like lines, tilted [degrees]
/// clockwise, optionally with a black scanner edge on the left.
img.Image _page({double degrees = 0, bool blackEdge = false}) {
  var page = img.Image(width: 800, height: 1100);
  img.fill(page, color: img.ColorRgb8(255, 255, 255));
  for (var y = 200; y < 900; y += 40) {
    img.fillRect(page, x1: 150, y1: y, x2: 650, y2: y + 8, color: img.ColorRgb8(20, 20, 20));
  }
  if (degrees != 0) page = rotateFree(page, degrees);
  if (blackEdge) img.fillRect(page, x1: 0, y1: 0, x2: 40, y2: page.height - 1, color: img.ColorRgb8(0, 0, 0));
  return page;
}

void main() {
  test('detectSkew finds the tilt and deskew straightens it', () {
    final tilted = _page(degrees: 3);
    expect(detectSkew(tilted), closeTo(3, 0.3));
    expect(detectSkew(deskew(tilted)).abs(), lessThan(0.4));
    expect(detectSkew(_page(degrees: -4.5)), closeTo(-4.5, 0.3));
    expect(detectSkew(_page()), closeTo(0, 0.2));
  });

  test('rotate quarter turns swaps width and height', () {
    final page = _page();
    final r = transformPage(page, const RotateOp(1));
    expect((r.width, r.height), (1100, 800));
    expect(transformPage(page, const RotateOp(4)).width, 800);
  });

  test('crop uses page fractions', () {
    final c = transformPage(_page(), const CropOp(0.25, 0.1, 0.75, 0.6));
    expect((c.width, c.height), (400, 550));
  });

  test('trim removes the black edge and blank margins', () {
    final t = trimBorders(_page(blackEdge: true));
    // Content spans x 150..650, y 200..908 plus a 4% margin.
    expect(t.width, lessThan(620));
    expect(t.height, lessThan(860));
    final leftColumn = [for (var y = 0; y < t.height; y += 50) t.getPixel(0, y).r];
    expect(leftColumn.every((v) => v > 200), isTrue, reason: 'black edge should be gone');
  });

  test('black & white yields pure black and white', () {
    final bw = blackAndWhite(_page(degrees: 2));
    final values = {for (final p in bw) p.r.toInt()};
    expect(values.difference({0, 255}), isEmpty);
  });

  test('applyPageOp round-trips encoded bytes', () {
    final bytes = encodePage(_page()).bytes;
    final out = applyPageOp((bytes, const AutoCorrectOp()));
    expect(out.width, greaterThan(0));
    expect(pageSize(out.bytes), (width: out.width, height: out.height));
  });

  test('interleave and deinterleave', () {
    expect(interleave([1, 3, 5, 2, 4, 6]), [1, 2, 3, 4, 5, 6]);
    expect(interleaveReversed([1, 3, 5, 6, 4, 2]), [1, 2, 3, 4, 5, 6]);
    expect(deinterleave([1, 2, 3, 4, 5]), [1, 3, 5, 2, 4]);
    expect(interleave([1, 3, 2]), [1, 2, 3]);
  });
}
