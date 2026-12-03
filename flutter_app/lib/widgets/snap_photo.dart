import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../theme/tokens.dart';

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
class SnapPhoto extends StatelessWidget {
  const SnapPhoto({super.key, this.file, this.bytes, this.size, this.radius = 12});

  final File? file;
  final Uint8List? bytes;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final logical = size ?? MediaQuery.sizeOf(context).shortestSide;
    final cache = (logical * pixelRatio).round().clamp(1, 2048);
    final child = bytes != null
        ? Image.memory(
            bytes!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
            cacheWidth: cache,
            errorBuilder: _fallback,
          )
        : file != null
            ? Image.file(
                file!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                cacheWidth: cache,
                errorBuilder: _fallback,
              )
            : const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Widget _fallback(BuildContext context, Object error, StackTrace? stack) {
    return ColoredBox(color: SnapColors.of(context).sheet);
  }
}
