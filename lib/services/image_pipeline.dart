import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/design_settings.dart';
import '../models/job_models.dart';

class ImageImportException implements Exception {
  const ImageImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ImagePipeline {
  const ImagePipeline();

  ProcessedDesign process({
    required Uint8List sourceBytes,
    required DesignSettings settings,
  }) {
    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const ImageImportException('The file is not a supported image');
    }
    var image = img.Image.from(decoded.frames.first);
    image = img.bakeOrientation(image);
    image = _flattenOnWhite(image);

    final aspect = (settings.widthMm / settings.heightMm).clamp(0.02, 50.0);
    final longSide = settings.detailPx.clamp(200, 1200);
    final int outW;
    final int outH;
    if (aspect >= 1) {
      outW = longSide;
      outH = math.max(2, (longSide / aspect).round());
    } else {
      outH = longSide;
      outW = math.max(2, (longSide * aspect).round());
    }

    image = img.copyResize(
      image,
      width: outW,
      height: outH,
      interpolation: img.Interpolation.cubic,
    );

    final rotation = settings.rotationDeg % 360;
    if (rotation.abs() > 0.001) {
      final rgba = image.convert(numChannels: 4);
      final rotated = img.copyRotate(
        rgba,
        angle: rotation,
        interpolation: img.Interpolation.linear,
      );
      image = _flattenOnWhite(rotated);
      image = _fitOnWhiteCanvas(image, outW, outH);
    }

    if (settings.brightness.abs() > 0.001 ||
        settings.contrast.abs() > 0.001) {
      image = img.adjustColor(
        image,
        brightness: (1 + settings.brightness / 100).clamp(0, 2),
        contrast: (1 + settings.contrast / 100).clamp(0, 2),
      );
    }
    image = img.grayscale(image);
    if (settings.invert) {
      image = img.invert(image);
    }
    final grayImage = image.convert(numChannels: 1);
    final gray = Uint8List.fromList(grayImage.toUint8List());
    return ProcessedDesign(
      image: grayImage,
      gray: gray,
      pngBytes: Uint8List.fromList(img.encodePng(grayImage)),
    );
  }

  img.Image _flattenOnWhite(img.Image image) {
    var source = image;
    if (source.hasPalette) source = source.convert(numChannels: 4);
    if (!source.hasAlpha) return source.convert(numChannels: 3);
    final background = img.Image(
      width: source.width,
      height: source.height,
      numChannels: 3,
      backgroundColor: img.ColorRgb8(255, 255, 255),
    );
    final merged = img.compositeImage(background, source);
    return merged.convert(numChannels: 3);
  }

  img.Image _fitOnWhiteCanvas(img.Image image, int width, int height) {
    if (image.width == width && image.height == height) return image;
    final scale = math.min(width / image.width, height / image.height);
    var newW = (image.width * scale).floor().clamp(1, width);
    var newH = (image.height * scale).floor().clamp(1, height);
    if (newW == image.width && newH == image.height) {
      // No resize needed; just add the white surround.
    } else if (newW != image.width || newH != image.height) {
      image = img.copyResize(
        image,
        width: newW,
        height: newH,
        interpolation: img.Interpolation.linear,
      );
    }
    return img.copyExpandCanvas(
      image,
      newWidth: width,
      newHeight: height,
      backgroundColor: img.ColorRgb8(255, 255, 255),
    );
  }

  /// Lowercase first row of the engraving pipeline for tests and previews.
  static double luminanceAt(ProcessedDesign design, double u, double v) {
    final x = (u * (design.width - 1)).clamp(0, design.width - 1.0);
    final y = (v * (design.height - 1)).clamp(0, design.height - 1.0);
    final x0 = x.floor();
    final y0 = y.floor();
    final x1 = math.min(x0 + 1, design.width - 1);
    final y1 = math.min(y0 + 1, design.height - 1);
    final fx = x - x0;
    final fy = y - y0;
    double at(int px, int py) => design.gray[py * design.width + px].toDouble();
    final top = at(x0, y0) * (1 - fx) + at(x1, y0) * fx;
    final bottom = at(x0, y1) * (1 - fx) + at(x1, y1) * fx;
    return (top * (1 - fy) + bottom * fy) / 255.0;
  }
}
