import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Page-correction operations for scanned pages — the NAPS2-style tools in
/// the scan preview (rotate, crop, deskew, trim borders, enhance, greyscale,
/// black & white, brightness/contrast).
///
/// Pure Dart (no Flutter) so they can run in a background isolate via
/// `compute` and be unit-tested. Every operation takes encoded page bytes
/// (JPEG or PNG) and returns a re-encoded JPEG plus its pixel size.

typedef PageImage = ({Uint8List bytes, int width, int height});

/// One operation, applied by [applyPageOp].
sealed class PageOp {
  const PageOp();
}

/// Quarter turns clockwise (1 = 90° right, -1 = 90° left, 2 = 180°).
class RotateOp extends PageOp {
  const RotateOp(this.quarterTurns);
  final int quarterTurns;
}

/// Crop to a rectangle given as fractions (0..1) of the page.
class CropOp extends PageOp {
  const CropOp(this.left, this.top, this.right, this.bottom);
  final double left, top, right, bottom;
}

/// Straighten a page scanned at a slight angle.
class DeskewOp extends PageOp {
  const DeskewOp();
}

/// Cut away scanner-lid shadows / black edges and blank margins.
class TrimOp extends PageOp {
  const TrimOp();
}

/// Auto-levels: stretch contrast so paper is white and ink is dark.
class EnhanceOp extends PageOp {
  const EnhanceOp();
}

/// Deskew + trim borders + enhance — the one-click "Auto-correct".
class AutoCorrectOp extends PageOp {
  const AutoCorrectOp();
}

class GreyscaleOp extends PageOp {
  const GreyscaleOp();
}

/// Black & white with an automatic (Otsu) threshold.
class BlackWhiteOp extends PageOp {
  const BlackWhiteOp();
}

/// [brightness] -100..100 (added), [contrast] -100..100 (scaled).
class AdjustOp extends PageOp {
  const AdjustOp({this.brightness = 0, this.contrast = 0});
  final int brightness;
  final int contrast;
}

const _jpegQuality = 90;

/// Decodes [bytes] (JPEG/PNG) to a 3-channel 8-bit image.
img.Image decodePage(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Not a readable image');
  if (decoded.numChannels == 3 && decoded.format == img.Format.uint8 && !decoded.hasPalette) return decoded;
  return decoded.convert(format: img.Format.uint8, numChannels: 3);
}

PageImage encodePage(img.Image image) =>
    (bytes: Uint8List.fromList(img.encodeJpg(image, quality: _jpegQuality)), width: image.width, height: image.height);

/// Stamps [dpi] into a JPEG's JFIF header so the PDF page comes out at the
/// real paper size (the encoder writes an aspect ratio only).
Uint8List withJpegDpi(Uint8List bytes, int dpi) {
  final isJfif = bytes.length > 18 &&
      bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF && bytes[3] == 0xE0 &&
      bytes[6] == 0x4A && bytes[7] == 0x46 && bytes[8] == 0x49 && bytes[9] == 0x46 && bytes[10] == 0;
  if (!isJfif || dpi <= 0 || dpi > 65535) return bytes;
  final out = Uint8List.fromList(bytes);
  out[13] = 1; // units: dots per inch
  out[14] = dpi >> 8;
  out[15] = dpi & 0xFF;
  out[16] = dpi >> 8;
  out[17] = dpi & 0xFF;
  return out;
}

/// A smaller copy (longest side [maxSide]) for live previews.
PageImage downscalePage((Uint8List, int) args) {
  final (bytes, maxSide) = args;
  final page = decodePage(bytes);
  final longest = math.max(page.width, page.height);
  if (longest <= maxSide) return encodePage(page);
  final s = maxSide / longest;
  return encodePage(img.copyResize(page, width: (page.width * s).round(), height: (page.height * s).round(), interpolation: img.Interpolation.average));
}

/// Width/height without a full decode where the format allows it.
({int width, int height}) pageSize(Uint8List bytes) {
  final decoder = img.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info != null && info.width > 0) return (width: info.width, height: info.height);
  final image = decodePage(bytes);
  return (width: image.width, height: image.height);
}

/// Entry point for `compute`: ([bytes], [op]) -> corrected page.
PageImage applyPageOp((Uint8List, PageOp) args) {
  final (bytes, op) = args;
  return encodePage(transformPage(decodePage(bytes), op));
}

img.Image transformPage(img.Image page, PageOp op) {
  switch (op) {
    case RotateOp(:final quarterTurns):
      final turns = quarterTurns % 4;
      return turns == 0 ? page : img.copyRotate(page, angle: 90 * turns);
    case CropOp(:final left, :final top, :final right, :final bottom):
      final x0 = (left.clamp(0.0, 1.0) * page.width).round();
      final y0 = (top.clamp(0.0, 1.0) * page.height).round();
      final x1 = (right.clamp(0.0, 1.0) * page.width).round();
      final y1 = (bottom.clamp(0.0, 1.0) * page.height).round();
      if (x1 - x0 < 8 || y1 - y0 < 8) return page;
      return img.copyCrop(page, x: x0, y: y0, width: x1 - x0, height: y1 - y0);
    case DeskewOp():
      return deskew(page);
    case TrimOp():
      return trimBorders(page);
    case EnhanceOp():
      return autoLevels(page);
    case AutoCorrectOp():
      return autoLevels(trimBorders(deskew(page)));
    case GreyscaleOp():
      return img.grayscale(page.clone());
    case BlackWhiteOp():
      return blackAndWhite(page);
    case AdjustOp(:final brightness, :final contrast):
      return adjust(page, brightness: brightness, contrast: contrast);
  }
}

num _lum(img.Pixel p) => 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;

/// A small greyscale copy for analysis — luminance bytes, row-major.
({Uint8List lum, int width, int height, double scale}) _analysisCopy(img.Image page, {int maxSide = 900}) {
  final longest = math.max(page.width, page.height);
  final scale = longest > maxSide ? maxSide / longest : 1.0;
  final small = scale < 1
      ? img.copyResize(page, width: (page.width * scale).round(), height: (page.height * scale).round(), interpolation: img.Interpolation.average)
      : page;
  final lum = Uint8List(small.width * small.height);
  var i = 0;
  for (final p in small) {
    lum[i++] = _lum(p).round().clamp(0, 255);
  }
  return (lum: lum, width: small.width, height: small.height, scale: scale);
}

/// Skew angle in degrees (positive = content tilted clockwise), found by
/// projection profiles: text lines give the sharpest row histogram when the
/// projection angle matches their tilt.
double detectSkew(img.Image page, {double maxAngle = 10}) {
  final a = _analysisCopy(page);
  final xs = <int>[];
  final ys = <int>[];
  // Skip a 3% frame so black scanner edges don't dominate.
  final mx = (a.width * 0.03).round();
  final my = (a.height * 0.03).round();
  for (var y = my; y < a.height - my; y++) {
    final row = y * a.width;
    for (var x = mx; x < a.width - mx; x++) {
      if (a.lum[row + x] < 128) {
        xs.add(x);
        ys.add(y);
      }
    }
  }
  if (xs.length < 150) return 0;
  // Mostly dark (a photo, a black page) — nothing to straighten against.
  if (xs.length > a.width * a.height * 0.5) return 0;

  final step = math.max(1, xs.length ~/ 60000);
  final offset = a.width + a.height;
  final bins = Int32List(2 * offset + 1);
  double score(double degrees) {
    final r = degrees * math.pi / 180;
    final s = math.sin(r);
    final c = math.cos(r);
    bins.fillRange(0, bins.length, 0);
    for (var i = 0; i < xs.length; i += step) {
      bins[(ys[i] * c - xs[i] * s).round() + offset]++;
    }
    var total = 0.0;
    for (var i = 1; i < bins.length; i++) {
      final d = bins[i] - bins[i - 1];
      total += d * d;
    }
    return total;
  }

  var best = 0.0;
  var bestScore = score(0);
  for (var deg = -maxAngle; deg <= maxAngle + 1e-9; deg += 0.5) {
    final sc = score(deg);
    if (sc > bestScore) {
      bestScore = sc;
      best = deg;
    }
  }
  final coarse = best;
  for (var deg = coarse - 0.5; deg <= coarse + 0.5 + 1e-9; deg += 0.1) {
    final sc = score(deg);
    if (sc > bestScore) {
      bestScore = sc;
      best = deg;
    }
  }
  return double.parse(best.toStringAsFixed(1));
}

/// Rotates by [degrees] clockwise, filling the uncovered corners white.
img.Image rotateFree(img.Image page, double degrees) {
  // Works on the raw RGB bytes with bilinear sampling: several times faster
  // than copyRotate plus a per-pixel alpha flatten on a full-size scan.
  final src = page.convert(format: img.Format.uint8, numChannels: 3);
  final sb = (src.data! as img.ImageDataUint8).data;
  final w = src.width;
  final h = src.height;
  final r = degrees * math.pi / 180;
  final c = math.cos(r);
  final s = math.sin(r);
  final ow = (w * c.abs() + h * s.abs()).ceil();
  final oh = (w * s.abs() + h * c.abs()).ceil();
  final out = img.Image(width: ow, height: oh, numChannels: 3);
  final ob = (out.data! as img.ImageDataUint8).data;
  ob.fillRange(0, ob.length, 255);

  final cx = w / 2 - 0.5;
  final cy = h / 2 - 0.5;
  final ocx = ow / 2 - 0.5;
  final ocy = oh / 2 - 0.5;
  final stride = w * 3;
  int at(int x, int y, int ch) => (x < 0 || y < 0 || x >= w || y >= h) ? 255 : sb[y * stride + x * 3 + ch];

  var o = 0;
  for (var oy = 0; oy < oh; oy++) {
    final dy = oy - ocy;
    for (var ox = 0; ox < ow; ox++, o += 3) {
      final dx = ox - ocx;
      // Inverse of a clockwise rotation (y axis pointing down).
      final sx = c * dx + s * dy + cx;
      final sy = -s * dx + c * dy + cy;
      if (sx <= -1 || sy <= -1 || sx >= w || sy >= h) continue;
      final x0 = sx.floor();
      final y0 = sy.floor();
      final fx = sx - x0;
      final fy = sy - y0;
      if (x0 >= 0 && y0 >= 0 && x0 + 1 < w && y0 + 1 < h) {
        final i00 = y0 * stride + x0 * 3;
        final i10 = i00 + 3;
        final i01 = i00 + stride;
        final i11 = i01 + 3;
        for (var ch = 0; ch < 3; ch++) {
          final top = sb[i00 + ch] + (sb[i10 + ch] - sb[i00 + ch]) * fx;
          final bottom = sb[i01 + ch] + (sb[i11 + ch] - sb[i01 + ch]) * fx;
          ob[o + ch] = (top + (bottom - top) * fy).round();
        }
      } else {
        for (var ch = 0; ch < 3; ch++) {
          final top = at(x0, y0, ch) + (at(x0 + 1, y0, ch) - at(x0, y0, ch)) * fx;
          final bottom = at(x0, y0 + 1, ch) + (at(x0 + 1, y0 + 1, ch) - at(x0, y0 + 1, ch)) * fx;
          ob[o + ch] = (top + (bottom - top) * fy).round();
        }
      }
    }
  }
  return out;
}

img.Image deskew(img.Image page) {
  final angle = detectSkew(page);
  if (angle.abs() < 0.15) return page;
  return rotateFree(page, -angle);
}

/// Removes dark scanner edges first, then blank margins (keeping a small
/// margin around the content).
img.Image trimBorders(img.Image page) {
  final a = _analysisCopy(page);
  final w = a.width;
  final h = a.height;
  double rowDark(int y, {int threshold = 110}) {
    var n = 0;
    for (var x = 0; x < w; x++) {
      if (a.lum[y * w + x] < threshold) n++;
    }
    return n / w;
  }

  double colDark(int x, {int threshold = 110}) {
    var n = 0;
    for (var y = 0; y < h; y++) {
      if (a.lum[y * w + x] < threshold) n++;
    }
    return n / h;
  }

  // 1. Dark edges (lid shadow, feeder background): rows/columns mostly dark.
  var top = 0, bottom = h - 1, left = 0, right = w - 1;
  while (top < h ~/ 3 && rowDark(top) > 0.6) {
    top++;
  }
  while (bottom > h * 2 ~/ 3 && rowDark(bottom) > 0.6) {
    bottom--;
  }
  while (left < w ~/ 3 && colDark(left) > 0.6) {
    left++;
  }
  while (right > w * 2 ~/ 3 && colDark(right) > 0.6) {
    right--;
  }

  // 2. Blank margins inside that: rows/columns with (almost) no ink.
  bool rowHasInk(int y) {
    var n = 0;
    for (var x = left; x <= right; x++) {
      if (a.lum[y * w + x] < 170) n++;
    }
    return n > math.max(2, (right - left) * 0.004);
  }

  bool colHasInk(int x) {
    var n = 0;
    for (var y = top; y <= bottom; y++) {
      if (a.lum[y * w + x] < 170) n++;
    }
    return n > math.max(2, (bottom - top) * 0.004);
  }

  var ct = top, cb = bottom, cl = left, cr = right;
  while (ct < cb && !rowHasInk(ct)) {
    ct++;
  }
  while (cb > ct && !rowHasInk(cb)) {
    cb--;
  }
  while (cl < cr && !colHasInk(cl)) {
    cl++;
  }
  while (cr > cl && !colHasInk(cr)) {
    cr--;
  }
  if (cb - ct < h * 0.05 || cr - cl < w * 0.05) {
    // Blank page — only the dark edges come off.
    ct = top;
    cb = bottom;
    cl = left;
    cr = right;
  } else {
    // Keep a margin of 4% of the page around the content, within the edges.
    final marginY = (h * 0.04).round();
    final marginX = (w * 0.04).round();
    ct = math.max(top, ct - marginY);
    cb = math.min(bottom, cb + marginY);
    cl = math.max(left, cl - marginX);
    cr = math.min(right, cr + marginX);
  }
  if (ct == 0 && cl == 0 && cb == h - 1 && cr == w - 1) return page;

  final s = a.scale;
  final x0 = (cl / s).floor().clamp(0, page.width - 1);
  final y0 = (ct / s).floor().clamp(0, page.height - 1);
  final x1 = ((cr + 1) / s).ceil().clamp(x0 + 1, page.width);
  final y1 = ((cb + 1) / s).ceil().clamp(y0 + 1, page.height);
  return img.copyCrop(page, x: x0, y: y0, width: x1 - x0, height: y1 - y0);
}

/// Stretches levels so the 1st percentile goes black and the 99th white.
img.Image autoLevels(img.Image page) {
  final a = _analysisCopy(page);
  final hist = List<int>.filled(256, 0);
  for (final v in a.lum) {
    hist[v]++;
  }
  final total = a.lum.length;
  int percentile(double p) {
    var acc = 0;
    for (var i = 0; i < 256; i++) {
      acc += hist[i];
      if (acc >= total * p) return i;
    }
    return 255;
  }

  final lo = percentile(0.01);
  final hi = percentile(0.99);
  if (hi - lo < 16 || (lo <= 2 && hi >= 253)) return page;
  final lut = Uint8List(256);
  for (var i = 0; i < 256; i++) {
    lut[i] = ((i - lo) * 255 / (hi - lo)).round().clamp(0, 255);
  }
  final out = page.clone();
  for (final p in out) {
    p.r = lut[p.r.toInt()];
    p.g = lut[p.g.toInt()];
    p.b = lut[p.b.toInt()];
  }
  return out;
}

img.Image blackAndWhite(img.Image page) {
  final a = _analysisCopy(page);
  final hist = List<int>.filled(256, 0);
  for (final v in a.lum) {
    hist[v]++;
  }
  // Otsu's threshold.
  final total = a.lum.length;
  var sum = 0.0;
  for (var i = 0; i < 256; i++) {
    sum += i * hist[i];
  }
  var sumB = 0.0, wB = 0, best = 0.0;
  var threshold = 128;
  for (var t = 0; t < 256; t++) {
    wB += hist[t];
    if (wB == 0) continue;
    final wF = total - wB;
    if (wF == 0) break;
    sumB += t * hist[t];
    final mB = sumB / wB;
    final mF = (sum - sumB) / wF;
    final between = wB * wF * (mB - mF) * (mB - mF);
    if (between > best) {
      best = between;
      threshold = t;
    }
  }
  final out = page.clone();
  for (final p in out) {
    final v = _lum(p) > threshold ? 255 : 0;
    p
      ..r = v
      ..g = v
      ..b = v;
  }
  return out;
}

img.Image adjust(img.Image page, {int brightness = 0, int contrast = 0}) {
  if (brightness == 0 && contrast == 0) return page;
  final c = contrast >= 0 ? 1 + contrast / 50 : 1 + contrast / 100;
  final b = brightness * 1.28;
  final lut = Uint8List(256);
  for (var i = 0; i < 256; i++) {
    lut[i] = ((i - 128) * c + 128 + b).round().clamp(0, 255);
  }
  final out = page.clone();
  for (final p in out) {
    p.r = lut[p.r.toInt()];
    p.g = lut[p.g.toInt()];
    p.b = lut[p.b.toInt()];
  }
  return out;
}

/// NAPS2's "Interleave": a stack scanned fronts-first then backs-first
/// (feeder without duplex) -> 1,2,3… in reading order.
List<T> interleave<T>(List<T> pages) {
  final half = (pages.length + 1) ~/ 2;
  final fronts = pages.sublist(0, half);
  final backs = pages.sublist(half);
  return [
    for (var i = 0; i < fronts.length; i++) ...[fronts[i], if (i < backs.length) backs[i]],
  ];
}

/// NAPS2's "Alternate interleave": the backs were scanned in reverse order.
List<T> interleaveReversed<T>(List<T> pages) {
  final half = (pages.length + 1) ~/ 2;
  return interleave([...pages.sublist(0, half), ...pages.sublist(half).reversed]);
}

/// NAPS2's "Deinterleave": odd pages first, then even pages.
List<T> deinterleave<T>(List<T> pages) => [
  for (var i = 0; i < pages.length; i += 2) pages[i],
  for (var i = 1; i < pages.length; i += 2) pages[i],
];
