import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../models/design_settings.dart';
import '../../models/job_models.dart';
import '../theme/carveloom_theme.dart';

/// Fast 3D height-field preview of the processed image.
///
/// The vertical scale in the preview is intentionally exaggerated. The STL
/// export and Z-layered G-code use real millimetres.
class ReliefPreview extends StatelessWidget {
  const ReliefPreview({
    super.key,
    required this.design,
    required this.settings,
  });

  final ProcessedDesign design;
  final ReliefSettings settings;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          gradient: const RadialGradient(
            center: Alignment(-0.3, -0.4),
            radius: 1.3,
            colors: [Color(0xFF1A3040), Color(0xFF070C11)],
          ),
          border: Border.all(color: BrandColors.border),
          borderRadius: BorderRadius.circular(18),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: _ReliefPainter(
              design: design,
              settings: settings,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReliefPainter extends CustomPainter {
  _ReliefPainter({required this.design, required this.settings});

  final ProcessedDesign design;
  final ReliefSettings settings;

  @override
  void paint(Canvas canvas, Size size) {
    final aspect = design.width / design.height;
    final gridLong = 46;
    final cols = aspect >= 1
        ? gridLong
        : math.max(2, (gridLong * aspect).round());
    final rows = aspect >= 1
        ? math.max(2, (gridLong / aspect).round())
        : gridLong;
    final n = cols;
    final m = rows;
    var heights = Float32List(m * n);
    for (var r = 0; r < m; r++) {
      for (var c = 0; c < n; c++) {
        final u = c / (n - 1);
        final v = r / (m - 1);
        heights[r * n + c] = _sample(u, v);
      }
    }
    heights = _smooth(heights, n, m, passes: 2);

    final base = math.min(size.width, size.height) * 0.31;
    final xExtent = aspect >= 1 ? base : base * aspect;
    final yExtent = aspect >= 1 ? base / aspect : base;
    final center = Offset(size.width / 2, size.height * 0.56);
    final yaw = settings.yawDeg * math.pi / 180;
    final pitch = settings.pitchDeg * math.pi / 180;
    final cosYaw = math.cos(yaw);
    final sinYaw = math.sin(yaw);
    final cosPitch = math.cos(pitch);
    final sinPitch = math.sin(pitch);
    final heightScale = 0.30 * base;
    final plateDepth = 0.10 * base;

    Offset project(double x, double y, double h) {
      final xr = x * cosYaw - y * sinYaw;
      final yr = x * sinYaw + y * cosYaw;
      final z = h * heightScale;
      return Offset(
        center.dx + xr,
        center.dy - yr * cosPitch - z * sinPitch,
      );
    }

    Offset projectBase(double x, double y, double zOffset) {
      final xr = x * cosYaw - y * sinYaw;
      final yr = x * sinYaw + y * cosYaw;
      return Offset(
        center.dx + xr,
        center.dy - yr * cosPitch - zOffset * sinPitch + plateDepth,
      );
    }

    double xAt(int c) => -xExtent + (2 * xExtent * c / (n - 1));
    double yAt(int r) => yExtent - (2 * yExtent * r / (m - 1));

    // Base plate and side skirt.
    final basePath = Path()
      ..moveTo(projectBase(xAt(0), yAt(0), 0).dx, projectBase(xAt(0), yAt(0), 0).dy)
      ..lineTo(projectBase(xAt(n - 1), yAt(0), 0).dx, projectBase(xAt(n - 1), yAt(0), 0).dy)
      ..lineTo(projectBase(xAt(n - 1), yAt(m - 1), 0).dx, projectBase(xAt(n - 1), yAt(m - 1), 0).dy)
      ..lineTo(projectBase(xAt(0), yAt(m - 1), 0).dx, projectBase(xAt(0), yAt(m - 1), 0).dy)
      ..close();
    canvas.drawPath(
      basePath,
      Paint()..color = const Color(0xFF071116),
    );

    void skirt(int c0, int r0, int c1, int r1) {
      final h0 = heights[r0 * n + c0];
      final h1 = heights[r1 * n + c1];
      final a = project(xAt(c0), yAt(r0), h0);
      final b = project(xAt(c1), yAt(r1), h1);
      final a0 = projectBase(xAt(c0), yAt(r0), 0);
      final b0 = projectBase(xAt(c1), yAt(r1), 0);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(b0.dx, b0.dy)
        ..lineTo(a0.dx, a0.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = const Color(0xFF12313C),
      );
    }

    for (var c = 0; c < n - 1; c++) {
      skirt(c, 0, c + 1, 0);
      skirt(c, m - 1, c + 1, m - 1);
    }
    for (var r = 0; r < m - 1; r++) {
      skirt(0, r, 0, r + 1);
      skirt(n - 1, r, n - 1, r + 1);
    }

    final cells = <_ReliefCell>[];
    const light = Vector3(0.38, -0.52, 0.76);
    for (var r = 0; r < m - 1; r++) {
      for (var c = 0; c < n - 1; c++) {
        final h00 = heights[r * n + c];
        final h10 = heights[r * n + c + 1];
        final h01 = heights[(r + 1) * n + c];
        final h11 = heights[(r + 1) * n + c + 1];
        final hAvg = (h00 + h10 + h01 + h11) / 4;
        final x0 = xAt(c);
        final x1 = xAt(c + 1);
        final y0 = yAt(r);
        final y1 = yAt(r + 1);
        final yr = (x0 + x1) / 2 * sinYaw + (y0 + y1) / 2 * cosYaw;
        final depth = yr * sinPitch - hAvg * cosPitch;
        final nL = (c > 0 ? heights[r * n + c - 1] : h00);
        final nR = (c + 2 < n ? heights[r * n + c + 2] : h10);
        final nU = (r > 0 ? heights[(r - 1) * n + c] : h00);
        final nD = (r + 2 < m ? heights[(r + 2) * n + c] : h01);
        final dhdx = (nR - nL) * 2.2;
        final dhdy = (nD - nU) * 2.2;
        final normal = Vector3(-dhdx, -dhdy, 1).normalized();
        final lightAmount =
            (normal.dot(light) * 0.5 + 0.5).clamp(0.0, 1.0).toDouble();
        final color = _surfaceColor(hAvg, lightAmount);
        final p00 = project(x0, y0, h00);
        final p10 = project(x1, y0, h10);
        final p01 = project(x0, y1, h01);
        final p11 = project(x1, y1, h11);
        final path = Path()
          ..moveTo(p00.dx, p00.dy)
          ..lineTo(p10.dx, p10.dy)
          ..lineTo(p11.dx, p11.dy)
          ..lineTo(p01.dx, p01.dy)
          ..close();
        cells.add(_ReliefCell(path, color, depth));
      }
    }
    cells.sort((a, b) => b.depth.compareTo(a.depth));
    for (final cell in cells) {
      canvas.drawPath(cell.path, Paint()..color = cell.color);
    }

    // Axis triad.
    final a = Offset(size.width - 44, size.height - 42);
    final axisPaint = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    void axis(Offset dir, String label, Color color) {
      final end = a + dir * 30;
      canvas.drawLine(a, end, axisPaint..color = color);
      final angle = math.atan2(dir.dy, dir.dx);
      final head = 7.0;
      final p1 = end -
          Offset(math.cos(angle - 0.55), math.sin(angle - 0.55)) * head;
      final p2 = end -
          Offset(math.cos(angle + 0.55), math.sin(angle + 0.55)) * head;
      canvas.drawLine(end, p1, axisPaint);
      canvas.drawLine(end, p2, axisPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontFamily: 'NotoSans',
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, end + const Offset(4, -5));
    }

    final xDir = Offset(
      cosYaw,
      -sinYaw * cosPitch,
    ).normalized(1);
    final yDir = Offset(
      -sinYaw,
      -cosYaw * cosPitch,
    ).normalized(1);
    final zDir = Offset(0, -sinPitch).normalized(1);
    axis(xDir, 'X', BrandColors.cyan);
    axis(yDir, 'Y', BrandColors.good);
    axis(zDir, 'Z', BrandColors.orange);
  }

  Float32List _smooth(Float32List source, int n, int m, {required int passes}) {
    var current = source;
    for (var pass = 0; pass < passes; pass++) {
      final next = Float32List(current.length);
      for (var r = 0; r < m; r++) {
        for (var c = 0; c < n; c++) {
          var sum = 0.0;
          var weight = 0.0;
          for (var dr = -1; dr <= 1; dr++) {
            final rr = r + dr;
            if (rr < 0 || rr >= m) continue;
            for (var dc = -1; dc <= 1; dc++) {
              final cc = c + dc;
              if (cc < 0 || cc >= n) continue;
              final w = (dr == 0 && dc == 0) ? 4.0 : 1.0;
              sum += current[rr * n + cc] * w;
              weight += w;
            }
          }
          next[r * n + c] = sum / weight;
        }
      }
      current = next;
    }
    return current;
  }

  double _sample(double u, double v) {
    final x = (u * (design.width - 1)).clamp(0, design.width - 1.0);
    final y = (v * (design.height - 1)).clamp(0, design.height - 1.0);
    final x0 = x.floor();
    final y0 = y.floor();
    final x1 = math.min(x0 + 1, design.width - 1);
    final y1 = math.min(y0 + 1, design.height - 1);
    final fx = x - x0;
    final fy = y - y0;
    double at(int px, int py) => design.gray[py * design.width + px] / 255;
    final top = at(x0, y0) * (1 - fx) + at(x1, y0) * fx;
    final bottom = at(x0, y1) * (1 - fx) + at(x1, y1) * fx;
    return top * (1 - fy) + bottom * fy;
  }

  Color _surfaceColor(double height, double light) {
    final deep = const Color(0xFFFF8A2A);
    final mid = const Color(0xFF8A5330);
    final high = const Color(0xFF314C5E);
    final base = height < 0.5
        ? Color.lerp(deep, mid, height * 2)!
        : Color.lerp(mid, high, (height - 0.5) * 2)!;
    final factor = 0.58 + 0.62 * light;
    return Color.fromARGB(
      255,
      (base.r * 255 * factor).round().clamp(0, 255),
      (base.g * 255 * factor).round().clamp(0, 255),
      (base.b * 255 * factor).round().clamp(0, 255),
    );
  }

  @override
  bool shouldRepaint(covariant _ReliefPainter oldDelegate) =>
      oldDelegate.design != design || oldDelegate.settings != settings;
}

class _ReliefCell {
  const _ReliefCell(this.path, this.color, this.depth);

  final Path path;
  final Color color;
  final double depth;
}

class Vector3 {
  const Vector3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  Vector3 normalized() {
    final length = math.sqrt(x * x + y * y + z * z);
    if (length == 0) return this;
    return Vector3(x / length, y / length, z / length);
  }

  double dot(Vector3 other) => x * other.x + y * other.y + z * other.z;
}

extension on Offset {
  Offset normalized(double factor) {
    final length = distance;
    if (length == 0) return Offset.zero;
    return Offset(dx / length * factor, dy / length * factor);
  }
}
