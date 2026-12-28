import 'dart:typed_data';

import 'package:carveloom_studio/core/app_info.dart';
import 'package:carveloom_studio/models/design_settings.dart';
import 'package:carveloom_studio/models/job_models.dart';
import 'package:carveloom_studio/models/machine_profile.dart';
import 'package:carveloom_studio/services/gcode_generator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

ProcessedDesign _design(int width, int height, int Function(int x, int y) luma) {
  final gray = Uint8List(width * height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      gray[y * width + x] = luma(x, y);
    }
  }
  return ProcessedDesign(
    image: img.Image(width: width, height: height, numChannels: 1),
    gray: gray,
    pngBytes: Uint8List(0),
  );
}

void main() {
  const generator = GcodeGenerator();
  const profile = MachineProfile(
    originX: 10,
    originY: 20,
    originZ: 5,
    laserMaxS: 1000,
  );

  test('grayscale raster generates GRBL-safe headers and coordinates', () {
    final design = _design(8, 8, (x, y) => x < 4 ? 0 : 255);
    final job = generator.generate(
      design: design,
      settings: const DesignSettings(
        widthMm: 20,
        heightMm: 20,
        mode: RasterMode.grayscale,
        powerPercent: 40,
        feedRate: 1200,
        lineInterval: 0.5,
        detailPx: 24,
      ),
      profile: profile,
    );
    final text = job.text;
    expect(text, contains('; ${AppInfo.name} ${AppInfo.version}'));
    expect(text, contains('G21'));
    expect(text, contains('G90'));
    expect(text, contains('M3 S0'));
    expect(text, contains('M5'));
    expect(text, isNot(contains('NaN')));
    expect(text, isNot(contains('Infinity')));
    expect(text, contains('S400'));
    expect(text, isNot(contains('G0 Z')));
    expect(job.pixelWidth, 40);
    expect(job.pixelHeight, 40);
    expect(job.burnSegments, greaterThan(0));
    // Every emitted coordinate is inside the design rectangle.
    for (final match in RegExp(r'X([0-9.]+)').allMatches(text)) {
      final x = double.parse(match.group(1)!);
      expect(x, inInclusiveRange(10.0, 30.01));
    }
    for (final match in RegExp(r'Y([0-9.]+)').allMatches(text)) {
      final y = double.parse(match.group(1)!);
      expect(y, inInclusiveRange(20.0, 40.01));
    }
  });

  test('dither and threshold modes emit only on/off power', () {
    final design = _design(16, 16, (x, y) => x * 16);
    for (final mode in [RasterMode.dither, RasterMode.threshold]) {
      final job = generator.generate(
        design: design,
        settings: DesignSettings(
          widthMm: 16,
          heightMm: 16,
          mode: mode,
          powerPercent: 25,
          detailPx: 40,
          lineInterval: 0.5,
          threshold: 50,
        ),
        profile: profile,
      );
      final sValues = RegExp(r'S([0-9]+)')
          .allMatches(job.text)
          .map((m) => int.parse(m.group(1)!))
          .toSet();
      expect(sValues.difference({0, 250}), isEmpty);
    }
  });

  test('Z-layered relief lowers Z, repeats passes and restores Z', () {
    final design = _design(10, 10, (x, y) => x * 10);
    final job = generator.generate(
      design: design,
      settings: const DesignSettings(
        widthMm: 10,
        heightMm: 10,
        powerPercent: 20,
        detailPx: 40,
        lineInterval: 0.5,
      ),
      profile: profile,
      relief: const ReliefSettings(
        layers: 4,
        zStepMm: 0.2,
        cumulative: true,
        layerZ: true,
      ),
      layeredRelief: true,
    );
    final text = job.text;
    expect(text, contains('layer 1/4'));
    expect(text, contains('layer 4/4'));
    expect(text, contains('G0 Z5.000'));
    expect(text, contains('G0 Z4.400'));
    expect(text.lastIndexOf('G0 Z5.000'), greaterThan(text.indexOf('layer 4/4')));
    expect(text, isNot(contains('NaN')));
  });

  test('rejects zero power and zero size', () {
    final design = _design(4, 4, (x, y) => 0);
    expect(
      () => generator.generate(
        design: design,
        settings: const DesignSettings(powerPercent: 0),
        profile: profile,
      ),
      throwsA(isA<GcodeGenerationException>()),
    );
    expect(
      () => generator.generate(
        design: design,
        settings: const DesignSettings(widthMm: 0),
        profile: profile,
      ),
      throwsA(isA<GcodeGenerationException>()),
    );
  });
}
