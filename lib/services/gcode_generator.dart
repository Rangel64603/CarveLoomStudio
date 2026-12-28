import 'dart:math' as math;
import 'dart:typed_data';

import '../core/app_info.dart';
import '../models/design_settings.dart';
import '../models/job_models.dart';
import '../models/machine_profile.dart';
import 'image_pipeline.dart';

class GcodeGenerator {
  const GcodeGenerator();

  GcodeJob generate({
    required ProcessedDesign design,
    required DesignSettings settings,
    required MachineProfile profile,
    ReliefSettings relief = const ReliefSettings(),
    bool layeredRelief = false,
  }) {
    if (settings.powerPercent <= 0) {
      throw const GcodeGenerationException('Power must be greater than zero');
    }
    if (settings.feedRate <= 0) {
      throw const GcodeGenerationException('Feed rate must be greater than zero');
    }
    if (settings.widthMm <= 0 || settings.heightMm <= 0) {
      throw const GcodeGenerationException('Size must be greater than zero');
    }

    final (gridW, gridH) = _gridSize(settings);
    final luma = Float32List(gridW * gridH);
    for (var row = 0; row < gridH; row++) {
      final v = (row + 0.5) / gridH;
      for (var col = 0; col < gridW; col++) {
        final u = (col + 0.5) / gridW;
        luma[row * gridW + col] = ImagePipeline.luminanceAt(design, u, v);
      }
    }

    final writer = _GcodeWriter(
      profile: profile,
      settings: settings,
      gridW: gridW,
      gridH: gridH,
    );
    writer.header(
      layered: layeredRelief,
      relief: relief,
    );

    if (layeredRelief) {
      final levels = Uint8List(gridW * gridH);
      for (var i = 0; i < luma.length; i++) {
        levels[i] = ((1 - luma[i]) * relief.layers)
            .ceil()
            .clamp(0, relief.layers)
            .toInt();
      }
      for (var layer = 0; layer < relief.layers; layer++) {
        final z = profile.originZ - layer * relief.zStepMm;
        writer.startLayer(layer, z, relief);
        for (var row = 0; row < gridH; row++) {
          bool onAt(int col) {
            final level = levels[row * gridW + col];
            return relief.cumulative ? level > layer : level == layer + 1;
          }
          writer.writeBinaryRow(row, onAt, writer.powerS);
        }
      }
      writer.raiseZ(profile.originZ);
    } else if (settings.mode == RasterMode.grayscale) {
      for (var row = 0; row < gridH; row++) {
        final values = Int32List(gridW);
        var any = false;
        for (var col = 0; col < gridW; col++) {
          final value = (writer.powerS * (1 - luma[row * gridW + col])).round();
          values[col] = value.clamp(0, writer.powerS).toInt();
          if (value > 0) any = true;
        }
        if (any) writer.writeGrayscaleRow(row, values);
      }
    } else {
      final Uint8List burn;
      if (settings.mode == RasterMode.dither) {
        burn = _floydSteinberg(luma, gridW, gridH, settings.threshold);
      } else {
        burn = Uint8List(luma.length);
        final threshold = settings.threshold.clamp(0, 100).toInt() / 100.0;
        for (var i = 0; i < luma.length; i++) {
          burn[i] = (1 - luma[i]) >= threshold ? 1 : 0;
        }
      }
      for (var row = 0; row < gridH; row++) {
        writer.writeBinaryRow(
          row,
          (col) => burn[row * gridW + col] != 0,
          writer.powerS,
        );
      }
    }

    writer.footer();
    final modeText = layeredRelief
        ? '3D relief, ${relief.layers} layers'
        : settings.mode.name;
    return GcodeJob(
      lines: writer.lines,
      pixelWidth: gridW,
      pixelHeight: gridH,
      estimatedSeconds: writer.estimatedSeconds,
      description: modeText,
      burnSegments: writer.burnSegments,
    );
  }

  (int, int) _gridSize(DesignSettings settings) {
    final maxPixels = settings.detailPx.clamp(200, 1000).toInt();
    final targetW = math.max(2, (settings.widthMm / settings.lineInterval).ceil());
    final targetH = math.max(2, (settings.heightMm / settings.lineInterval).ceil());
    final long = math.max(targetW, targetH);
    final scale = long > maxPixels ? maxPixels / long : 1.0;
    return (
      math.max(2, (targetW * scale).floor()),
      math.max(2, (targetH * scale).floor()),
    );
  }

  Uint8List _floydSteinberg(Float32List luma, int w, int h, int thresholdPct) {
    final work = Float32List.fromList(luma);
    final out = Uint8List(w * h);
    final threshold = thresholdPct.clamp(0, 100).toInt() / 100.0 * 255.0;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        final old = work[i] * 255.0;
        final dark = old < threshold;
        final newValue = dark ? 0.0 : 255.0;
        out[i] = dark ? 1 : 0;
        final error = old - newValue;
        if (x + 1 < w) work[i + 1] += error * 7 / 16 / 255.0;
        if (y + 1 < h) {
          final below = (y + 1) * w + x;
          if (x > 0) work[below - 1] += error * 3 / 16 / 255.0;
          work[below] += error * 5 / 16 / 255.0;
          if (x + 1 < w) work[below + 1] += error * 1 / 16 / 255.0;
        }
      }
    }
    return out;
  }
}

class GcodeGenerationException implements Exception {
  const GcodeGenerationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _GcodeWriter {
  _GcodeWriter({
    required this.profile,
    required this.settings,
    required this.gridW,
    required this.gridH,
  }) {
    cellW = settings.widthMm / gridW;
    cellH = settings.heightMm / gridH;
    powerS = ((settings.powerPercent / 100) * profile.laserMaxS).round();
  }

  final MachineProfile profile;
  final DesignSettings settings;
  final int gridW;
  final int gridH;
  final List<String> lines = [];

  late final double cellW;
  late final double cellH;
  late final int powerS;

  bool _feedWritten = false;
  int _rowSequence = 0;
  double _cursorX = 0;
  double _distanceMm = 0;
  int burnSegments = 0;

  double get estimatedSeconds =>
      settings.feedRate <= 0 ? 0 : _distanceMm / settings.feedRate * 60;

  void header({required bool layered, required ReliefSettings relief}) {
    lines.add('; ${AppInfo.name} ${AppInfo.version}');
    lines.add('; mode: ${layered ? '3D relief ${relief.layers} layers' : settings.mode.name}');
    lines.add('; size: ${settings.widthMm.toStringAsFixed(2)} x ${settings.heightMm.toStringAsFixed(2)} mm');
    lines.add('; grid: $gridW x $gridH px, power ${settings.powerPercent}% of ${profile.laserMaxS}');
    lines.add('; origin: X${profile.originX.toStringAsFixed(3)} Y${profile.originY.toStringAsFixed(3)}');
    lines.add('G21');
    lines.add('G90');
    lines.add('G94');
    lines.add('M5');
  }

  void startLayer(int index, double z, ReliefSettings relief) {
    lines.add('; layer ${index + 1}/${relief.layers}');
    lines.add('M5');
    lines.add('G0 Z${z.toStringAsFixed(3)}');
    _feedWritten = false;
  }

  void raiseZ(double z) {
    lines.add('M5');
    lines.add('G0 Z${z.toStringAsFixed(3)}');
  }

  void footer() {
    lines.add('M5');
    lines.add('; end ${settings.mode.name == 'grayscale' ? 'raster' : settings.mode.name}');
  }

  void writeGrayscaleRow(int row, Int32List values) {
    final direction = (_rowSequence++ % 2 == 0) ? 1 : -1;
    final y = profile.originY + settings.heightMm - (row + 0.5) * cellH;
    final left = profile.originX;
    final right = profile.originX + settings.widthMm;
    final startX = direction == 1 ? left : right;
    _startRow(y, startX);
    for (var k = 0; k < gridW; k++) {
      final col = direction == 1 ? k : gridW - 1 - k;
      final targetX = direction == 1
          ? profile.originX + (col + 1) * cellW
          : profile.originX + col * cellW;
      final power = values[col].clamp(0, powerS).toInt();
      _g1(targetX, y, power);
      if (power > 0) burnSegments++;
      _cursorX = targetX;
    }
    _endRow();
  }

  void writeBinaryRow(
    int row,
    bool Function(int col) onAt,
    int power,
  ) {
    final direction = (_rowSequence++ % 2 == 0) ? 1 : -1;
    final y = profile.originY + settings.heightMm - (row + 0.5) * cellH;
    final left = profile.originX;
    final right = profile.originX + settings.widthMm;
    final startX = direction == 1 ? left : right;
    var any = false;
    for (var col = 0; col < gridW; col++) {
      if (onAt(col)) {
        any = true;
        break;
      }
    }
    if (!any) return;
    _startRow(y, startX);
    var cursor = startX;
    var k = 0;
    while (k < gridW) {
      final col = direction == 1 ? k : gridW - 1 - k;
      if (!onAt(col)) {
        k++;
        continue;
      }
      final runStartCol = col;
      var lastCol = col;
      while (k + 1 < gridW) {
        final next = direction == 1 ? k + 1 : gridW - 2 - k;
        if (!onAt(next)) break;
        lastCol = next;
        k++;
      }
      final runStartX = direction == 1
          ? profile.originX + runStartCol * cellW
          : profile.originX + (runStartCol + 1) * cellW;
      final runEndX = direction == 1
          ? profile.originX + (lastCol + 1) * cellW
          : profile.originX + lastCol * cellW;
      if ((runStartX - cursor).abs() > 0.0001) {
        _g1(runStartX, y, 0);
        cursor = runStartX;
      }
      _g1(runEndX, y, power);
      burnSegments++;
      cursor = runEndX;
      k++;
      if (lastCol == (direction == 1 ? gridW - 1 : 0)) break;
    }
    _endRow();
  }

  void _startRow(double y, double x) {
    lines.add('M5');
    lines.add('G0 X${x.toStringAsFixed(3)} Y${y.toStringAsFixed(3)}');
    lines.add('M3 S0');
    _cursorX = x;
  }

  void _endRow() {
    lines.add('M5');
  }

  void _g1(double x, double y, int power) {
    final distance = (x - _cursorX).abs();
    _distanceMm += distance;
    final feed = _feedWritten ? '' : ' F${settings.feedRate}';
    _feedWritten = true;
    lines.add(
      'G1 X${x.toStringAsFixed(3)} Y${y.toStringAsFixed(3)} S$power$feed',
    );
  }

  @override
  String toString() => 'GcodeWriter(${lines.length} lines)';
}
