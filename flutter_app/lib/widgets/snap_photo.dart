import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

import '../domain/meal_jpeg.dart';
import '../theme/palettes.dart';

/// Remembers photo paths that exist so lists do not stat the disk on every frame.
class PhotoPresence {
  const PhotoPresence._();

  static final _yes = <String>{};

  static bool exists(String? path) {
    if (path == null || path.isEmpty) return false;
    if (_yes.contains(path)) return true;
    if (!File(path).existsSync()) return false;
    if (_yes.length > 256) _yes.remove(_yes.first);
    _yes.add(path);
    return true;
  }
}

/// A decoded photo capped to its display size so scrolling stays light.
class SnapPhoto extends StatefulWidget {
  const SnapPhoto({super.key, this.file, this.bytes, this.size, this.radius = 12});

  final File? file;
  final Uint8List? bytes;
  final double? size;
  final double radius;

  @override
  State<SnapPhoto> createState() => _SnapPhotoState();
}

class _SnapPhotoState extends State<SnapPhoto> {
  img.Image? _pixels;
  Uint8List? _bytes;
  var _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(SnapPhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file?.path != widget.file?.path || oldWidget.bytes != widget.bytes || oldWidget.size != widget.size) _load();
  }

  void _load() {
    final generation = ++_generation;
    _pixels = null;
    _bytes = null;
    final bytes = widget.bytes;
    final file = widget.file;
    final logical = widget.size;
    Future<void>(() {
      if (!mounted || generation != _generation) return;
      try {
        final data = bytes ?? _readSmall(file);
        if (data == null || !mounted || generation != _generation) return;
        if (!MealJpeg.withinPixelBudget(data)) return;
        img.Image? pixels;
        Uint8List? shown = data;
        if (logical != null && logical <= 160) {
          final decoded = img.decodeImage(data);
          if (decoded != null) {
            final target = logical.round().clamp(1, 128);
            pixels = decoded.width == target ? decoded : img.copyResize(decoded, width: target);
            shown = null;
          }
        }
        if (!mounted || generation != _generation) return;
        setState(() {
          _pixels = pixels;
          _bytes = shown;
        });
      } on Object {
        // A missing file or a bad decode keeps the meal wash.
      }
    });
  }

  Uint8List? _readSmall(File? file) {
    if (file == null || !file.existsSync()) return null;
    if (file.lengthSync() > 2 * 1024 * 1024) return null;
    return file.readAsBytesSync();
  }

  @override
  Widget build(BuildContext context) {
    final pixels = _pixels;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = widget.size == null ? MealJpeg.maxEdge : (widget.size! * dpr).round().clamp(1, MealJpeg.maxEdge);
    final child = pixels != null
        ? CustomPaint(painter: _PixelPainter(pixels), child: SizedBox(width: widget.size, height: widget.size))
        : _bytes == null
            ? const SizedBox.shrink()
            : Image.memory(
                _bytes!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                cacheWidth: cacheWidth,
              );
    return RepaintBoundary(
      child: ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: ColoredBox(color: SnapPalette.of(context).meal.withValues(alpha: 0.2), child: child),
      ),
      ),
    );
  }
}

class _PixelPainter extends CustomPainter {
  const _PixelPainter(this.image);

  final img.Image image;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final sx = size.width / image.width;
    final sy = size.height / image.height;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final pixel = image.getPixel(x, y);
        final alpha = pixel.a.round();
        paint.color = Color.fromARGB(alpha == 0 ? 255 : alpha, pixel.r.round(), pixel.g.round(), pixel.b.round());
        canvas.drawRect(Rect.fromLTWH(x * sx, y * sy, sx + 0.15, sy + 0.15), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PixelPainter oldDelegate) => oldDelegate.image != image;
}
