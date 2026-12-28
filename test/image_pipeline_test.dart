import 'dart:typed_data';

import 'package:carveloom_studio/models/design_settings.dart';
import 'package:carveloom_studio/services/image_pipeline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _png(int width, int height, int Function(int x, int y) luma) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final value = luma(x, y).clamp(0, 255);
      image.setPixelRgba(x, y, value, value, value, 255);
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  const pipeline = ImagePipeline();

  test('resizes to the requested aspect and inverts tone', () {
    final source = _png(20, 10, (x, y) => x < 10 ? 0 : 255);
    final result = pipeline.process(
      sourceBytes: source,
      settings: const DesignSettings(widthMm: 40, heightMm: 20, detailPx: 200),
    );
    expect(result.width / result.height, closeTo(2.0, 0.02));
    expect(result.gray.length, result.width * result.height);
    // Left side is black, right side is white.
    expect(result.gray[0], lessThan(10));
    expect(result.gray[result.width - 1], greaterThan(245));
  });

  test('transparent corners become white after rotation', () {
    final image = img.Image(width: 20, height: 20, numChannels: 4);
    for (var y = 0; y < 20; y++) {
      for (var x = 0; x < 20; x++) {
        if (x < 10) {
          image.setPixelRgba(x, y, 0, 0, 0, 255);
        } else {
          image.setPixelRgba(x, y, 0, 0, 0, 0);
        }
      }
    }
    final result = pipeline.process(
      sourceBytes: Uint8List.fromList(img.encodePng(image)),
      settings: const DesignSettings(
        widthMm: 20,
        heightMm: 20,
        rotationDeg: 45,
        detailPx: 160,
      ),
    );
    // The rotated canvas corners are opaque white, never black.
    expect(result.gray[0], greaterThan(245));
    expect(result.gray[result.width - 1], greaterThan(245));
    expect(result.gray[(result.height - 1) * result.width], greaterThan(245));
  });

  test('rejects non-image bytes', () {
    expect(
      () => pipeline.process(
        sourceBytes: Uint8List.fromList([1, 2, 3, 4]),
        settings: const DesignSettings(),
      ),
      throwsA(isA<ImageImportException>()),
    );
  });
}
