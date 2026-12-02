import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class MealJpeg {
  const MealJpeg._();

  static const maxEdge = 1024;
  static const maxBytes = 900000;

  static bool swapsAxes(int orientation) => orientation == 5 || orientation == 6 || orientation == 7 || orientation == 8;

  static (int, int) uprightSize(int w, int h, int orientation) => swapsAxes(orientation) ? (h, w) : (w, h);

  static (int, int) scaledSize(int w, int h, {int edge = maxEdge}) {
    if (w <= 0 || h <= 0) return (1, 1);
    final long = w > h ? w : h;
    final scale = long > edge ? edge / long : 1.0;
    final nw = (w * scale).round().clamp(1, 100000);
    final nh = (h * scale).round().clamp(1, 100000);
    return (nw, nh);
  }

  /// Bakes EXIF orientation, caps the long edge, and keeps the JPEG under [maxBytes].
  /// The result is a fresh JPEG, so location EXIF is not carried forward.
  static Uint8List encode(Uint8List raw, {int edge = maxEdge, int quality = 80, int limit = maxBytes}) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) throw const FormatException('unreadable photo');
    final upright = img.bakeOrientation(decoded);
    var currentEdge = edge;
    var q = quality;
    var current = _scale(upright, currentEdge);
    var out = Uint8List.fromList(img.encodeJpg(current, quality: q));
    while (out.length > limit && q > 45) {
      q -= 10;
      out = Uint8List.fromList(img.encodeJpg(current, quality: q));
    }
    while (out.length > limit && currentEdge > 480) {
      currentEdge = (currentEdge * 0.75).round();
      current = _scale(upright, currentEdge);
      out = Uint8List.fromList(img.encodeJpg(current, quality: q < 45 ? 45 : q));
    }
    return out;
  }

  static img.Image _scale(img.Image src, int edge) {
    final size = scaledSize(src.width, src.height, edge: edge);
    if (size.$1 == src.width && size.$2 == src.height) return src;
    return img.copyResize(src, width: size.$1, height: size.$2, interpolation: img.Interpolation.linear);
  }

  /// Runs [encode] off the UI isolate.
  static Future<Uint8List> encodeAsync(Uint8List raw) => compute(encodeMealJpeg, raw);

  /// Runs [luminance] off the UI isolate.
  static Future<(List<int>, int, int)> luminanceAsync(Uint8List raw) => compute(sampleMealLuminance, raw);

  /// Luminance of a small copy, used by the blur / dark / glare check.
  static (List<int>, int, int) luminance(Uint8List raw, {int sample = 128}) {
    final decoded = img.decodeImage(raw);
    if (decoded == null) return (const <int>[], 0, 0);
    final upright = img.bakeOrientation(decoded);
    final h = (sample * upright.height / upright.width).round().clamp(3, 10000);
    final small = img.copyResize(upright, width: sample, height: h);
    final lum = List<int>.filled(small.width * small.height, 0);
    for (var y = 0; y < small.height; y++) {
      for (var x = 0; x < small.width; x++) {
        final p = small.getPixel(x, y);
        lum[y * small.width + x] = ((p.r * 299 + p.g * 587 + p.b * 114) / 1000).round().clamp(0, 255);
      }
    }
    return (lum, small.width, small.height);
  }
}

Uint8List encodeMealJpeg(Uint8List raw) => MealJpeg.encode(raw);

(List<int>, int, int) sampleMealLuminance(Uint8List raw) => MealJpeg.luminance(raw);
