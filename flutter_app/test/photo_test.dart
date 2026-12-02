import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:snapfast/domain/meal_jpeg.dart';
import 'package:snapfast/domain/photo_quality.dart';

void main() {
  test('orientation 6 swaps axes and the long edge is capped', () {
    expect(MealJpeg.swapsAxes(6), isTrue);
    expect(MealJpeg.swapsAxes(1), isFalse);
    expect(MealJpeg.uprightSize(3000, 2000, 6), (2000, 3000));
    expect(MealJpeg.scaledSize(3000, 2000), (1024, 683));
  });

  test('encode bakes orientation and stays under the byte cap', () {
    final wide = img.Image(width: 40, height: 20);
    img.fill(wide, color: img.ColorRgb8(10, 180, 40));
    wide.setPixelRgb(0, 0, 255, 0, 0);
    wide.exif.imageIfd.orientation = 6;
    final raw = Uint8List.fromList(img.encodeJpg(wide));
    final out = MealJpeg.encode(raw);
    final decoded = img.decodeJpg(out)!;
    expect(decoded.height, greaterThan(decoded.width));
    expect(out.length, lessThanOrEqualTo(MealJpeg.maxBytes));

    final big = img.Image(width: 1600, height: 900);
    for (var y = 0; y < big.height; y += 3) {
      for (var x = 0; x < big.width; x += 3) {
        big.setPixelRgb(x, y, (x + y) % 255, x % 255, 40);
      }
    }
    final encoded = MealJpeg.encode(Uint8List.fromList(img.encodeJpg(big, quality: 95)));
    final sized = img.decodeJpg(encoded)!;
    expect(sized.width, lessThanOrEqualTo(1024));
    expect(sized.height, lessThanOrEqualTo(1024));
    expect(encoded.length, lessThanOrEqualTo(MealJpeg.maxBytes));
    expect(sized.width > sized.height ? sized.width : sized.height, 1024);
  });

  test('dark, glare, and blur hold the upload', () {
    final dark = List<int>.filled(30 * 30, 20);
    expect(PhotoQuality.assess(dark, 30, 30), contains(PhotoIssue.dark));
    expect(PhotoQuality.holdUpload(PhotoQuality.assess(dark, 30, 30)), isTrue);

    final glare = List<int>.filled(20 * 20, 120);
    for (var i = 0; i < 40; i++) {
      glare[i] = 255;
    }
    expect(PhotoQuality.assess(glare, 20, 20), contains(PhotoIssue.glare));

    final sharp = List<int>.generate(16 * 16, (i) => i.isEven ? 20 : 220);
    final issues = PhotoQuality.assess(sharp, 16, 16);
    expect(issues.contains(PhotoIssue.blur), isFalse);

    final flat = List<int>.filled(16 * 16, 140);
    expect(PhotoQuality.assess(flat, 16, 16), contains(PhotoIssue.blur));
  });
}
