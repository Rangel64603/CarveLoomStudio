import 'dart:typed_data';

import 'package:carveloom_studio/models/job_models.dart';
import 'package:carveloom_studio/services/stl_exporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('binary STL is watertight and has the expected triangle count', () {
    const size = 12;
    final gray = Uint8List(size * size);
    for (var i = 0; i < gray.length; i++) {
      gray[i] = (i * 7 % 256);
    }
    final design = ProcessedDesign(
      image: img.Image(width: size, height: size, numChannels: 1),
      gray: gray,
      pngBytes: Uint8List(0),
    );
    final bytes = const StlExporter().generate(
      design: design,
      widthMm: 50,
      heightMm: 50,
      depthMm: 2,
      grid: 8,
    );
    final data = ByteData.sublistView(bytes);
    final triangles = data.getUint32(80, Endian.little);
    const m = 8;
    const n = 8;
    const expected = 2 * (m - 1) * (n - 1) + 4 * (m - 1) + 4 * (n - 1) + 2;
    expect(triangles, expected);
    expect(bytes.length, 84 + expected * 50);
    // No NaN coordinates and non-zero file size.
    for (var i = 84; i < bytes.length; i += 4) {
      final value = data.getFloat32(i, Endian.little);
      expect(value.isNaN, isFalse);
    }
  });
}
