import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A conservative on-device check before a photo is uploaded.
///
/// Only a flat, nearly gray frame is held back. Pale food such as rice stays
/// unsure and is still sent. Anything the check cannot read is also sent.
enum FoodGate { unsure, unlikely }

class FoodGateCheck {
  const FoodGateCheck._();

  static const minEdge = 8;
  static const grayChroma = 12.0;
  static const flatVariance = 25.0;

  static FoodGate assess(Uint8List jpeg) {
    final decoded = img.decodeImage(jpeg);
    if (decoded == null) return FoodGate.unsure;
    final upright = img.bakeOrientation(decoded);
    if (upright.width < minEdge || upright.height < minEdge) return FoodGate.unsure;
    final small = img.copyResize(upright, width: 48, height: (48 * upright.height / upright.width).round().clamp(minEdge, 48));
    final n = small.width * small.height;
    if (n < minEdge * minEdge) return FoodGate.unsure;
    var chroma = 0.0;
    final lum = List<int>.filled(n, 0);
    for (var y = 0; y < small.height; y++) {
      for (var x = 0; x < small.width; x++) {
        final pixel = small.getPixel(x, y);
        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();
        final maxC = r > g ? (r > b ? r : b) : (g > b ? g : b);
        final minC = r < g ? (r < b ? r : b) : (g < b ? g : b);
        chroma += (maxC - minC);
        lum[y * small.width + x] = ((r * 299 + g * 587 + b * 114) / 1000).round().clamp(0, 255);
      }
    }
    final meanChroma = chroma / n;
    final variance = _laplacian(lum, small.width, small.height);
    if (meanChroma < grayChroma && variance < flatVariance) return FoodGate.unlikely;
    return FoodGate.unsure;
  }

  static double _laplacian(List<int> lum, int w, int h) {
    var lapSum = 0.0;
    var lapSq = 0.0;
    var count = 0;
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        final l = (4 * lum[i] - lum[i - 1] - lum[i + 1] - lum[i - w] - lum[i + w]).toDouble();
        lapSum += l;
        lapSq += l * l;
        count++;
      }
    }
    if (count == 0) return flatVariance;
    final mean = lapSum / count;
    return lapSq / count - mean * mean;
  }
}
