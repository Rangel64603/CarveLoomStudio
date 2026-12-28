import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/job_models.dart';
import 'image_pipeline.dart';

/// Creates a watertight relief plaque as binary STL.
///
/// The processed image is used as a height map: white = high, black = low.
/// Units are millimetres. This is a real 3D model that can be inspected or
/// 3D-printed; it is separate from the experimental Z-layered laser G-code.
class StlExporter {
  const StlExporter({this.baseThicknessMm = 2.0});

  final double baseThicknessMm;

  Uint8List generate({
    required ProcessedDesign design,
    required double widthMm,
    required double heightMm,
    required double depthMm,
    int grid = 160,
  }) {
    final aspect = design.width / design.height;
    final m = aspect >= 1 ? grid : math.max(2, (grid * aspect).round());
    final n = aspect >= 1 ? math.max(2, (grid / aspect).round()) : grid;
    final heights = Float32List(m * n);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < m; c++) {
        final luma = ImagePipeline.luminanceAt(
          design,
          c / (m - 1),
          r / (n - 1),
        );
        heights[r * m + c] = baseThicknessMm + depthMm * luma;
      }
    }
    double xAt(int c) => widthMm * c / (m - 1);
    double yAt(int r) => heightMm * (1 - r / (n - 1));
    _V topVertex(int c, int r) => _V(xAt(c), yAt(r), heights[r * m + c].toDouble());
    _V bottomVertex(int c, int r) => _V(xAt(c), yAt(r), 0);

    final topTriangles = 2 * (m - 1) * (n - 1);
    final wallTriangles = 4 * (m - 1) + 4 * (n - 1);
    final total = topTriangles + wallTriangles + 2;
    final data = ByteData(84 + total * 50);
    final header = latin1.encode('CarveLoom Studio 3D relief STL');
    for (var i = 0; i < header.length && i < 80; i++) {
      data.setUint8(i, header[i]);
    }
    data.setUint32(80, total, Endian.little);
    var offset = 84;
    void triangle(_V a, _V b, _V c) {
      final ux = b.x - a.x, uy = b.y - a.y, uz = b.z - a.z;
      final vx = c.x - a.x, vy = c.y - a.y, vz = c.z - a.z;
      var nx = uy * vz - uz * vy;
      var ny = uz * vx - ux * vz;
      var nz = ux * vy - uy * vx;
      final length = math.sqrt(nx * nx + ny * ny + nz * nz);
      if (length > 0) {
        nx /= length;
        ny /= length;
        nz /= length;
      }
      data.setFloat32(offset, nx, Endian.little);
      data.setFloat32(offset + 4, ny, Endian.little);
      data.setFloat32(offset + 8, nz, Endian.little);
      final values = [a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z];
      for (var i = 0; i < values.length; i++) {
        data.setFloat32(offset + 12 + i * 4, values[i], Endian.little);
      }
      data.setUint16(offset + 48, 0, Endian.little);
      offset += 50;
    }

    // Top surface.
    for (var r = 0; r < n - 1; r++) {
      for (var c = 0; c < m - 1; c++) {
        final p00 = topVertex(c, r);
        final p10 = topVertex(c + 1, r);
        final p01 = topVertex(c, r + 1);
        final p11 = topVertex(c + 1, r + 1);
        triangle(p00, p11, p10);
        triangle(p00, p01, p11);
      }
    }

    // Front wall (image bottom, y = 0, outward -Y).
    for (var c = 0; c < m - 1; c++) {
      final t0 = topVertex(c, n - 1);
      final t1 = topVertex(c + 1, n - 1);
      final b0 = bottomVertex(c, n - 1);
      final b1 = bottomVertex(c + 1, n - 1);
      triangle(t0, b0, b1);
      triangle(t0, b1, t1);
    }

    // Back wall (image top, y = height, outward +Y).
    for (var c = 0; c < m - 1; c++) {
      final t0 = topVertex(c, 0);
      final t1 = topVertex(c + 1, 0);
      final b0 = bottomVertex(c, 0);
      final b1 = bottomVertex(c + 1, 0);
      triangle(t0, b1, b0);
      triangle(t0, t1, b1);
    }

    // Left wall (x = 0, outward -X).
    for (var r = 0; r < n - 1; r++) {
      final t0 = topVertex(0, r);
      final t1 = topVertex(0, r + 1);
      final b0 = bottomVertex(0, r);
      final b1 = bottomVertex(0, r + 1);
      triangle(t0, b0, b1);
      triangle(t0, b1, t1);
    }

    // Right wall (x = width, outward +X).
    for (var r = 0; r < n - 1; r++) {
      final t0 = topVertex(m - 1, r);
      final t1 = topVertex(m - 1, r + 1);
      final b0 = bottomVertex(m - 1, r);
      final b1 = bottomVertex(m - 1, r + 1);
      triangle(t0, b1, b0);
      triangle(t0, t1, b1);
    }

    // Bottom face at z = 0, outward -Z.
    final q00 = _V(0, heightMm, 0);
    final q10 = _V(widthMm, heightMm, 0);
    final q01 = _V(0, 0, 0);
    final q11 = _V(widthMm, 0, 0);
    triangle(q00, q10, q11);
    triangle(q00, q11, q01);

    return data.buffer.asUint8List();
  }
}

class _V {
  const _V(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;
}
