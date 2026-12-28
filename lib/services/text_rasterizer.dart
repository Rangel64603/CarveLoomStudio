import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../models/design_settings.dart';

class TextRasterException implements Exception {
  const TextRasterException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Rasterises editable Unicode text using the bundled Noto Sans family.
class TextRasterizer {
  const TextRasterizer();

  Future<Uint8List> rasterize(TextJobSettings settings) async {
    final text = settings.text.trim();
    if (text.isEmpty) {
      throw const TextRasterException('Text is empty');
    }
    const maxWidth = 1400.0;
    const padding = 40.0;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: const Color(0xFF000000),
          fontSize: settings.fontSize,
          fontWeight: settings.bold ? FontWeight.w700 : FontWeight.w400,
          fontStyle: settings.italic ? FontStyle.italic : FontStyle.normal,
          fontFamily: 'NotoSans',
          fontFamilyFallback: const [
            'NotoSansSC',
            'NotoSansDevanagari',
            'NotoSans',
          ],
        ),
      ),
      textAlign: switch (settings.alignment) {
        TextAlignment.left => TextAlign.left,
        TextAlignment.center => TextAlign.center,
        TextAlignment.right => TextAlign.right,
      },
      textDirection: TextDirection.ltr,
      maxLines: null,
    );
    painter.layout(maxWidth: maxWidth);
    final width = (maxWidth + padding * 2).ceil();
    final height = (painter.height + padding * 2).ceil();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    painter.paint(canvas, const Offset(padding, padding));
    final picture = recorder.endRecording();
    final uiImage = await picture.toImage(width, height);
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    uiImage.dispose();
    if (byteData == null) {
      throw const TextRasterException('Could not rasterise text');
    }
    final decoded = img.decodeImage(byteData.buffer.asUint8List());
    if (decoded == null) {
      throw const TextRasterException('Could not rasterise text');
    }
    var minX = decoded.width;
    var minY = decoded.height;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final p = decoded.getPixel(x, y);
        if (p.luminance < 245) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
        }
      }
    }
    if (maxX < 0 || maxY < 0) {
      throw const TextRasterException('Text is empty');
    }
    final margin = math.min(24, math.min(minX, minY));
    final crop = img.copyCrop(
      decoded,
      x: math.max(0, minX - margin),
      y: math.max(0, minY - margin),
      width: math.min(decoded.width, maxX + margin + 1) -
          math.max(0, minX - margin),
      height: math.min(decoded.height, maxY + margin + 1) -
          math.max(0, minY - margin),
    );
    return Uint8List.fromList(img.encodePng(crop));
  }
}
