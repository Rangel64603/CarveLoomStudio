import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../l10n/app_strings.dart';
import '../../models/design_settings.dart';
import '../../models/grbl_status.dart';
import '../../models/machine_profile.dart';
import '../../services/design_controller.dart';
import '../../services/machine_controller.dart';
import '../theme/carveloom_theme.dart';

class BedPreview extends StatelessWidget {
  const BedPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final design = context.watch<DesignController>();
    final machine = context.watch<MachineController>();
    final machineProfile = context.watch<AppController>().profile;
    final s = context.s;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          gradient: const RadialGradient(
            center: Alignment(-0.3, -0.35),
            radius: 1.2,
            colors: [Color(0xFF162534), Color(0xFF080D13)],
          ),
          border: Border.all(color: BrandColors.border),
          borderRadius: BorderRadius.circular(18),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final canvasSize = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final bed = _BedGeometry.fit(
              canvasSize,
              machineProfile.bedWidthMm,
              machineProfile.bedHeightMm,
            );
            final designRect = _BedGeometry.artworkRect(
              bed,
              machineProfile,
              design.settings.widthMm,
              design.settings.heightMm,
            );
            final outside = !_BedGeometry.artworkFits(
              machineProfile,
              design.settings,
            );
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _BedPainter(
                      profile: machineProfile,
                      bed: bed,
                    ),
                  ),
                ),
                if (design.processed != null)
                  Positioned.fromRect(
                    rect: designRect,
                    child: Opacity(
                      opacity: 0.96,
                      child: Image.memory(
                        design.processed!.pngBytes,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _OverlayPainter(
                      profile: machineProfile,
                      bed: bed,
                      artwork: designRect,
                      outside: outside,
                      livePosition:
                          machine.phase == ConnectionPhase.connected
                              ? machine.position
                              : null,
                    ),
                  ),
                ),
                if (design.processed == null)
                  Positioned.fill(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(26),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: BrandColors.background.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: BrandColors.border),
                          ),
                          child: Text(
                            s.t('noArtworkTitle'),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: BrandColors.muted),
                          ),
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      if (constraints.maxWidth >= 390)
                        _PreviewChip(
                          label:
                              '${machineProfile.bedWidthMm.toStringAsFixed(0)} × ${machineProfile.bedHeightMm.toStringAsFixed(0)} mm',
                          icon: Icons.grid_4x4_rounded,
                        ),
                      const Spacer(),
                      if (machine.phase == ConnectionPhase.connected)
                        _LiveChip(position: machine.position)
                      else
                        _PreviewChip(
                          label: s.t('connectionDisconnected'),
                          icon: Icons.power_off_rounded,
                          color: BrandColors.muted,
                        ),
                    ],
                  ),
                ),
                if (design.isProcessing)
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({
    required this.label,
    required this.icon,
    this.color = BrandColors.muted,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: BrandColors.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: BrandColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: BrandColors.text,
                  fontSize: 10,
                ),
          ),
        ],
      ),
    );
  }
}

class _LiveChip extends StatelessWidget {
  const _LiveChip({required this.position});

  final MachinePosition position;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: BrandColors.background.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: BrandColors.danger.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: BrandColors.danger,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'X ${position.x.toStringAsFixed(1)}  Y ${position.y.toStringAsFixed(1)}  Z ${position.z.toStringAsFixed(1)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: BrandColors.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}

class _BedGeometry {
  static Rect fit(Size canvas, double bedW, double bedH) {
    const padding = 28.0;
    final aspect = bedW / bedH;
    final availW = math.max(40.0, canvas.width - padding * 2);
    final availH = math.max(40.0, canvas.height - padding * 2 - 20);
    double w = availW;
    double h = w / aspect;
    if (h > availH) {
      h = availH;
      w = h * aspect;
    }
    return Rect.fromCenter(
      center: Offset(canvas.width / 2, canvas.height / 2 + 8),
      width: w,
      height: h,
    );
  }

  static bool artworkFits(MachineProfile profile, DesignSettings settings) =>
      profile.originX >= 0 &&
      profile.originY >= 0 &&
      profile.originX + settings.widthMm <= profile.bedWidthMm + 0.01 &&
      profile.originY + settings.heightMm <= profile.bedHeightMm + 0.01;

  static Rect artworkRect(
    Rect bed,
    MachineProfile profile,
    double widthMm,
    double heightMm,
  ) {
    return Rect.fromLTWH(
      bed.left + (profile.originX / profile.bedWidthMm) * bed.width,
      bed.top +
          ((profile.bedHeightMm - profile.originY - heightMm) /
                  profile.bedHeightMm) *
              bed.height,
      (widthMm / profile.bedWidthMm) * bed.width,
      (heightMm / profile.bedHeightMm) * bed.height,
    );
  }

  static Offset point(Rect bed, MachineProfile profile, double x, double y) {
    return Offset(
      bed.left + (x / profile.bedWidthMm) * bed.width,
      bed.top + ((profile.bedHeightMm - y) / profile.bedHeightMm) * bed.height,
    );
  }
}

class _BedPainter extends CustomPainter {
  _BedPainter({required this.profile, required this.bed});

  final MachineProfile profile;
  final Rect bed;

  @override
  void paint(Canvas canvas, Size size) {
    final major = _niceStep(math.max(profile.bedWidthMm, profile.bedHeightMm) / 7);
    final minor = major / 5;
    final gridPaint = Paint()
      ..color = const Color(0xFF223443)
      ..strokeWidth = 1;
    final majorPaint = Paint()
      ..color = const Color(0xFF345064)
      ..strokeWidth = 1.2;
    final labelStyle = TextStyle(
      color: const Color(0xFF7690A3),
      fontFamily: 'NotoSans',
      fontFamilyFallback: const ['NotoSansSC', 'NotoSansDevanagari'],
      fontSize: 9,
    );

    canvas.save();
    canvas.clipRect(bed);
    final firstX = (0.0 / minor).floor();
    final lastX = (profile.bedWidthMm / minor).ceil();
    for (var i = firstX; i <= lastX; i++) {
      final mm = i * minor;
      final x = bed.left + (mm / profile.bedWidthMm) * bed.width;
      final isMajor = (mm / major - (mm / major).round()).abs() < 0.001;
      canvas.drawLine(
        Offset(x, bed.top),
        Offset(x, bed.bottom),
        isMajor ? majorPaint : gridPaint,
      );
      if (isMajor && mm <= profile.bedWidthMm + 0.01) {
        _paintText(
          canvas,
          mm.toStringAsFixed(0),
          Offset(x + 3, bed.bottom + 4),
          labelStyle,
        );
      }
    }
    final firstY = 0;
    final lastY = (profile.bedHeightMm / minor).ceil();
    for (var i = firstY; i <= lastY; i++) {
      final mm = i * minor;
      final y = bed.bottom - (mm / profile.bedHeightMm) * bed.height;
      final isMajor = (mm / major - (mm / major).round()).abs() < 0.001;
      canvas.drawLine(
        Offset(bed.left, y),
        Offset(bed.right, y),
        isMajor ? majorPaint : gridPaint,
      );
      if (isMajor && mm > 0.01) {
        _paintText(
          canvas,
          mm.toStringAsFixed(0),
          Offset(bed.left - 23, y - 5),
          labelStyle,
        );
      }
    }
    canvas.restore();

    final border = Paint()
      ..color = const Color(0xFF5A7D94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRect(bed, border);

    // X / Y direction marks.
    final axisPaint = Paint()
      ..color = BrandColors.cyan
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final xEnd = Offset(bed.right + 14, bed.bottom);
    canvas.drawLine(Offset(bed.right, bed.bottom), xEnd, axisPaint);
    canvas.drawLine(
      xEnd,
      Offset(xEnd.dx - 6, xEnd.dy - 4),
      axisPaint,
    );
    canvas.drawLine(
      xEnd,
      Offset(xEnd.dx - 6, xEnd.dy + 4),
      axisPaint,
    );
    final yEnd = Offset(bed.left, bed.top - 14);
    canvas.drawLine(Offset(bed.left, bed.top), yEnd, axisPaint);
    canvas.drawLine(
      yEnd,
      Offset(yEnd.dx - 4, yEnd.dy + 6),
      axisPaint,
    );
    canvas.drawLine(
      yEnd,
      Offset(yEnd.dx + 4, yEnd.dy + 6),
      axisPaint,
    );
    _paintText(
      canvas,
      'X',
      Offset(xEnd.dx + 3, xEnd.dy - 7),
      labelStyle.copyWith(color: BrandColors.cyan, fontSize: 11),
    );
    _paintText(
      canvas,
      'Y',
      Offset(yEnd.dx - 12, yEnd.dy - 3),
      labelStyle.copyWith(color: BrandColors.cyan, fontSize: 11),
    );
  }

  @override
  bool shouldRepaint(covariant _BedPainter oldDelegate) =>
      oldDelegate.profile != profile || oldDelegate.bed != bed;
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.profile,
    required this.bed,
    required this.artwork,
    required this.outside,
    required this.livePosition,
  });

  final MachineProfile profile;
  final Rect bed;
  final Rect artwork;
  final bool outside;
  final MachinePosition? livePosition;

  @override
  void paint(Canvas canvas, Size size) {
    final color = outside ? BrandColors.danger : BrandColors.orange;
    _dashedRect(
      canvas,
      artwork,
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke,
    );

    final origin = _BedGeometry.point(
      bed,
      profile,
      profile.originX,
      profile.originY,
    );
    final originPaint = Paint()
      ..color = BrandColors.cyan
      ..strokeWidth = 1.5;
    canvas.drawLine(origin - const Offset(8, 0), origin + const Offset(8, 0), originPaint);
    canvas.drawLine(origin - const Offset(0, 8), origin + const Offset(0, 8), originPaint);
    canvas.drawCircle(origin, 4.5, originPaint..style = PaintingStyle.stroke);
    _paintText(
      canvas,
      '0',
      origin + const Offset(7, 7),
      const TextStyle(color: BrandColors.cyan, fontSize: 9, fontFamily: 'NotoSans'),
    );

    final live = livePosition;
    if (live != null) {
      final x = live.x;
      final y = live.y;
      final pos = _BedGeometry.point(bed, profile, x, y);
      final glow = Paint()
        ..color = BrandColors.danger.withValues(alpha: 0.13)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, 24, glow);
      final cross = Paint()
        ..color = BrandColors.danger
        ..strokeWidth = 1.2;
      canvas.drawLine(Offset(pos.dx, bed.top), Offset(pos.dx, bed.bottom), cross..color = cross.color.withValues(alpha: 0.32));
      canvas.drawLine(Offset(bed.left, pos.dy), Offset(bed.right, pos.dy), cross..color = cross.color.withValues(alpha: 0.32));
      canvas.drawCircle(pos, 6, Paint()..color = BrandColors.danger.withValues(alpha: 0.16));
      canvas.drawCircle(pos, 3, Paint()..color = BrandColors.danger);
    }
  }

  void _dashedRect(Canvas canvas, Rect rect, Paint paint) {
    const dash = 7.0;
    const gap = 5.0;
    void line(Offset a, Offset b) {
      final total = (b - a).distance;
      if (total <= 0) return;
      final dir = (b - a) / total;
      var d = 0.0;
      while (d < total) {
        final end = math.min(d + dash, total);
        canvas.drawLine(a + dir * d, a + dir * end, paint);
        d += dash + gap;
      }
    }

    line(rect.topLeft, rect.topRight);
    line(rect.topRight, rect.bottomRight);
    line(rect.bottomRight, rect.bottomLeft);
    line(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter oldDelegate) =>
      oldDelegate.profile != profile ||
      oldDelegate.bed != bed ||
      oldDelegate.artwork != artwork ||
      oldDelegate.outside != outside ||
      oldDelegate.livePosition != livePosition;
}

void _paintText(Canvas canvas, String text, Offset offset, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, offset);
}

double _niceStep(double raw) {
  if (raw <= 0) return 50;
  final exp = (math.log(raw) / math.ln10).floor();
  final base = math.pow(10, exp).toDouble();
  final fraction = raw / base;
  final nice = fraction <= 1
      ? 1
      : fraction <= 2
          ? 2
          : fraction <= 5
              ? 5
              : 10;
  return nice * base;
}
