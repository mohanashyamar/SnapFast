enum PhotoIssue { blur, dark, glare }

class PhotoQuality {
  const PhotoQuality._();

  static const darkMean = 55.0;
  static const glareShare = 0.08;
  static const blurVariance = 60.0;

  /// [lum] is row-major luminance 0..255.
  static Set<PhotoIssue> assess(List<int> lum, int w, int h) {
    if (w < 3 || h < 3 || lum.length < w * h) return {};
    final out = <PhotoIssue>{};
    var sum = 0;
    var blown = 0;
    final n = w * h;
    for (var i = 0; i < n; i++) {
      sum += lum[i];
      if (lum[i] >= 250) blown++;
    }
    final mean = sum / n;
    if (mean < darkMean) out.add(PhotoIssue.dark);
    if (blown / n > glareShare) out.add(PhotoIssue.glare);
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
    final meanL = lapSum / count;
    final variance = lapSq / count - meanL * meanL;
    if (variance < blurVariance && !out.contains(PhotoIssue.dark)) out.add(PhotoIssue.blur);
    return out;
  }

  static bool holdUpload(Set<PhotoIssue> issues) => issues.isNotEmpty;
}

class CaptureGuidance {
  const CaptureGuidance._();

  static const frame = 'Fill the frame with the plate.';
  static const angle = 'A top-down view helps.';
  static const light = 'Even light helps. The torch is there if the room is dim.';
  static const fallback = 'Type the meal, or scan a barcode, when a photo is hard.';

  static String issueCopy(Set<PhotoIssue> issues) {
    final parts = <String>[];
    if (issues.contains(PhotoIssue.blur)) parts.add('This looks soft. Hold the phone steady.');
    if (issues.contains(PhotoIssue.dark)) parts.add('This looks dim. More light helps.');
    if (issues.contains(PhotoIssue.glare)) parts.add('A bright spot covers the food. Tilt a little.');
    if (parts.isEmpty) return 'A clearer photo is easier to read.';
    return parts.join(' ');
  }
}
