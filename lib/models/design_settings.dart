enum RasterMode { grayscale, dither, threshold }

enum TextAlignment { left, center, right }

class DesignSettings {
  const DesignSettings({
    this.widthMm = 100,
    this.heightMm = 100,
    this.lockAspect = true,
    this.rotationDeg = 0,
    this.contrast = 0,
    this.brightness = 0,
    this.invert = false,
    this.mode = RasterMode.dither,
    this.powerPercent = 30,
    this.feedRate = 1500,
    this.lineInterval = 0.2,
    this.detailPx = 450,
    this.threshold = 50,
  });

  final double widthMm;
  final double heightMm;
  final bool lockAspect;

  /// Flat rotation around the image centre. The rotated image is scaled to fit
  /// inside the physical design rectangle.
  final double rotationDeg;

  /// Range -100..100.
  final double contrast;
  final double brightness;
  final bool invert;

  final RasterMode mode;
  final int powerPercent;
  final int feedRate;
  final double lineInterval;

  /// Longest side of the processed raster and generated scan grid.
  final int detailPx;

  /// Darkness percent threshold used by [RasterMode.threshold].
  final int threshold;

  DesignSettings copyWith({
    double? widthMm,
    double? heightMm,
    bool? lockAspect,
    double? rotationDeg,
    double? contrast,
    double? brightness,
    bool? invert,
    RasterMode? mode,
    int? powerPercent,
    int? feedRate,
    double? lineInterval,
    int? detailPx,
    int? threshold,
  }) {
    return DesignSettings(
      widthMm: widthMm ?? this.widthMm,
      heightMm: heightMm ?? this.heightMm,
      lockAspect: lockAspect ?? this.lockAspect,
      rotationDeg: rotationDeg ?? this.rotationDeg,
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      invert: invert ?? this.invert,
      mode: mode ?? this.mode,
      powerPercent: powerPercent ?? this.powerPercent,
      feedRate: feedRate ?? this.feedRate,
      lineInterval: lineInterval ?? this.lineInterval,
      detailPx: detailPx ?? this.detailPx,
      threshold: threshold ?? this.threshold,
    );
  }
}

class TextJobSettings {
  const TextJobSettings({
    this.text = '',
    this.alignment = TextAlignment.center,
    this.fontSize = 112,
    this.bold = false,
    this.italic = false,
  });

  final String text;
  final TextAlignment alignment;
  final double fontSize;
  final bool bold;
  final bool italic;

  TextJobSettings copyWith({
    String? text,
    TextAlignment? alignment,
    double? fontSize,
    bool? bold,
    bool? italic,
  }) {
    return TextJobSettings(
      text: text ?? this.text,
      alignment: alignment ?? this.alignment,
      fontSize: fontSize ?? this.fontSize,
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
    );
  }
}

class ReliefSettings {
  const ReliefSettings({
    this.depthMm = 2.0,
    this.layers = 4,
    this.zStepMm = 0.2,
    this.cumulative = true,
    this.layerZ = false,
    this.yawDeg = -32,
    this.pitchDeg = 56,
  });

  final double depthMm;
  final int layers;
  final double zStepMm;
  final bool cumulative;

  /// When true the 3D job lowers Z layer by layer. Experimental: verify Z
  /// clearance and focus on your machine before using it.
  final bool layerZ;
  final double yawDeg;
  final double pitchDeg;

  double get layerCutDepthMm => layers * zStepMm;

  ReliefSettings copyWith({
    double? depthMm,
    int? layers,
    double? zStepMm,
    bool? cumulative,
    bool? layerZ,
    double? yawDeg,
    double? pitchDeg,
  }) {
    return ReliefSettings(
      depthMm: depthMm ?? this.depthMm,
      layers: layers ?? this.layers,
      zStepMm: zStepMm ?? this.zStepMm,
      cumulative: cumulative ?? this.cumulative,
      layerZ: layerZ ?? this.layerZ,
      yawDeg: yawDeg ?? this.yawDeg,
      pitchDeg: pitchDeg ?? this.pitchDeg,
    );
  }
}
