import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Builds side-by-side comparisons from two audit folders.
///
/// `dart run tool/audit_compare.dart before after compare-dir contact-sheet`
void main(List<String> args) {
  if (args.length != 4) {
    stderr.writeln('Usage: dart run tool/audit_compare.dart <before> <after> <compare-dir> <contact-sheet>');
    exit(64);
  }
  final before = Directory(args[0]);
  final after = Directory(args[1]);
  final out = Directory(args[2])..createSync(recursive: true);
  final names = before
      .listSync()
      .whereType<File>()
      .map((file) => file.uri.pathSegments.last)
      .where((name) => name.endsWith('.png') && File('${after.path}/$name').existsSync())
      .toList()
    ..sort();
  final thumbs = <img.Image>[];
  var delta = 0.0;
  var samples = 0;
  for (final name in names) {
    final left = img.decodePng(File('${before.path}/$name').readAsBytesSync());
    final right = img.decodePng(File('${after.path}/$name').readAsBytesSync());
    if (left == null || right == null) continue;
    final width = math.min(left.width, right.width);
    final height = math.min(left.height, right.height);
    const gap = 16;
    final canvas = img.Image(width: width * 2 + gap, height: height, numChannels: 4);
    img.fill(canvas, color: img.ColorRgba8(232, 236, 240, 255));
    img.compositeImage(canvas, left, dstW: width, dstH: height);
    img.compositeImage(canvas, right, dstX: width + gap, dstW: width, dstH: height);
    File('${out.path}/$name').writeAsBytesSync(img.encodePng(canvas));
    thumbs.add(img.copyResize(canvas, width: 220));
    for (var y = 0; y < height; y += 8) {
      for (var x = 0; x < width; x += 8) {
        final a = left.getPixel(x, y);
        final b = right.getPixel(x, y);
        delta += (a.r - b.r).abs() + (a.g - b.g).abs() + (a.b - b.b).abs();
        samples++;
      }
    }
  }
  const cols = 4;
  final rows = (thumbs.length / cols).ceil();
  const pad = 8;
  final cellW = thumbs.isEmpty ? 0 : thumbs.first.width;
  final cellH = thumbs.isEmpty ? 0 : thumbs.map((thumb) => thumb.height).reduce(math.max);
  final sheet = img.Image(width: cols * cellW + (cols + 1) * pad, height: rows * cellH + (rows + 1) * pad, numChannels: 4);
  img.fill(sheet, color: img.ColorRgba8(18, 22, 28, 255));
  for (var i = 0; i < thumbs.length; i++) {
    final col = i % cols;
    final row = i ~/ cols;
    img.compositeImage(sheet, thumbs[i], dstX: pad + col * (cellW + pad), dstY: pad + row * (cellH + pad));
  }
  File(args[3]).writeAsBytesSync(img.encodePng(sheet));
  final mean = samples == 0 ? 0 : delta / samples;
  stdout.writeln('pairs ${names.length} mean-channel-delta ${mean.toStringAsFixed(2)} contact ${args[3]}');
}
