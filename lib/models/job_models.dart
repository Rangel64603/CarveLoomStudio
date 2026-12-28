import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ProcessedDesign {
  const ProcessedDesign({
    required this.image,
    required this.gray,
    required this.pngBytes,
  });

  final img.Image image;

  /// One byte per pixel, 0 = black (burn) and 255 = white.
  final Uint8List gray;
  final Uint8List pngBytes;

  int get width => image.width;
  int get height => image.height;
}

class GcodeJob {
  const GcodeJob({
    required this.lines,
    required this.pixelWidth,
    required this.pixelHeight,
    required this.estimatedSeconds,
    required this.description,
    required this.burnSegments,
  });

  final List<String> lines;
  final int pixelWidth;
  final int pixelHeight;
  final double estimatedSeconds;
  final String description;
  final int burnSegments;

  String get text => '${lines.join('\n')}\n';
  int get byteCount => lines.fold<int>(0, (sum, line) => sum + line.length + 1);
}

enum AccessKind { free, trial, licensed, expired }

class LicensePayload {
  const LicensePayload({
    required this.id,
    required this.plan,
    required this.issued,
    required this.licensee,
  });

  final String id;
  final String plan;
  final DateTime issued;
  final String licensee;
}

class AccessInfo {
  const AccessInfo({
    required this.kind,
    this.remainingDays = 0,
    this.trialStarted,
    this.trialEnds,
    this.license,
  });

  final AccessKind kind;
  final int remainingDays;
  final DateTime? trialStarted;
  final DateTime? trialEnds;
  final LicensePayload? license;

  bool get isAllowed =>
      kind == AccessKind.free ||
      kind == AccessKind.licensed ||
      kind == AccessKind.trial;

  bool get isTrial => kind == AccessKind.trial;
  bool get isExpired => kind == AccessKind.expired;
  bool get isFree => kind == AccessKind.free;
  bool get isLicensed => kind == AccessKind.licensed;
}
