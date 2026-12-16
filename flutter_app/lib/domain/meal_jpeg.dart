import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Decoded meal photos stay in a small cache. The capture path already
/// shrinks the file; this caps what the UI keeps in memory.
class PhotoBudget {
  const PhotoBudget._();

  static const images = 48;
  static const bytes = 24 * 1024 * 1024;
}

class MealJpeg {
  const MealJpeg._();

  static const maxEdge = 1024;
  static const maxBytes = 900000;

  /// Decoded bitmaps above this are refused before the pixel buffer is built.
  static const maxPixels = 12 * 1000 * 1000;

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

  /// Width and height from a JPEG header. Null when the file is not a JPEG.
  static (int, int)? jpegSize(Uint8List raw) {
    if (raw.length < 4 || raw[0] != 0xFF || raw[1] != 0xD8) return null;
    var i = 2;
    while (i + 8 < raw.length) {
      if (raw[i] != 0xFF) {
        i++;
        continue;
      }
      final marker = raw[i + 1];
      if (marker == 0xD8 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
        i += 2;
        continue;
      }
      if (marker == 0xD9 || marker == 0xDA) return null;
      if (i + 3 >= raw.length) return null;
      final length = (raw[i + 2] << 8) | raw[i + 3];
      if (length < 2 || i + 2 + length > raw.length) return null;
      if (marker == 0xC0 || marker == 0xC1 || marker == 0xC2) {
        if (i + 8 >= raw.length) return null;
        final height = (raw[i + 5] << 8) | raw[i + 6];
        final width = (raw[i + 7] << 8) | raw[i + 8];
        if (width <= 0 || height <= 0) return null;
        return (width, height);
      }
      i += 2 + length;
    }
    return null;
  }

  static bool withinPixelBudget(Uint8List raw) {
    final size = jpegSize(raw);
    if (size == null) return raw.length <= 8 * 1024 * 1024;
    return size.$1 * size.$2 <= maxPixels;
  }

  /// Bakes EXIF orientation, caps the long edge, and keeps the JPEG under [maxBytes].
  /// The result is a fresh JPEG, so location EXIF is not carried forward.
  static Uint8List encode(Uint8List raw, {int edge = maxEdge, int quality = 80, int limit = maxBytes}) {
    final size = jpegSize(raw);
    if (size != null && size.$1 * size.$2 > maxPixels) throw const FormatException('too large');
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
