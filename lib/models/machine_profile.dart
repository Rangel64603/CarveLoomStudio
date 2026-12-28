import 'dart:convert';

/// All local machine settings. Values are stored on-device only.
class MachineProfile {
  const MachineProfile({
    this.name = 'Feungsake F90 · MKS DLC32 V2',
    this.bedWidthMm = 400,
    this.bedHeightMm = 400,
    this.zTravelMm = 100,
    this.originX = 0,
    this.originY = 0,
    this.originZ = 0,
    this.laserMaxS = 1000,
    this.jogFeed = 1000,
    this.serialBaud = 115200,
    this.wifiHost = '192.168.4.1',
    this.wifiTcpPort = 8080,
    this.wifiWsUrl = 'ws://192.168.4.1:81/',
    this.softLimits = false,
    this.hardLimits = false,
    this.homingEnabled = false,
    this.invertHomingX = false,
    this.invertHomingY = false,
    this.invertHomingZ = false,
    this.homingFeed = 200,
    this.homingSeek = 3000,
    this.maxTravelX = 400,
    this.maxTravelY = 400,
    this.maxTravelZ = 100,
    this.maxRateX = 8000,
    this.maxRateY = 8000,
    this.maxRateZ = 600,
    this.useLaserMode = true,
  });

  final String name;

  /// Usable work area shown in the coordinate preview.
  final double bedWidthMm;
  final double bedHeightMm;
  final double zTravelMm;

  /// Work origin in machine coordinates. Jobs are emitted in absolute machine
  /// coordinates offset by this origin.
  final double originX;
  final double originY;
  final double originZ;

  final int laserMaxS;
  final int jogFeed;
  final int serialBaud;

  final String wifiHost;
  final int wifiTcpPort;
  final String wifiWsUrl;

  // GRBL settings written by "Apply limit settings".
  final bool softLimits;
  final bool hardLimits;
  final bool homingEnabled;
  final bool invertHomingX;
  final bool invertHomingY;
  final bool invertHomingZ;
  final double homingFeed;
  final double homingSeek;
  final double maxTravelX;
  final double maxTravelY;
  final double maxTravelZ;
  final double maxRateX;
  final double maxRateY;
  final double maxRateZ;
  final bool useLaserMode;

  MachineProfile copyWith({
    String? name,
    double? bedWidthMm,
    double? bedHeightMm,
    double? zTravelMm,
    double? originX,
    double? originY,
    double? originZ,
    int? laserMaxS,
    int? jogFeed,
    int? serialBaud,
    String? wifiHost,
    int? wifiTcpPort,
    String? wifiWsUrl,
    bool? softLimits,
    bool? hardLimits,
    bool? homingEnabled,
    bool? invertHomingX,
    bool? invertHomingY,
    bool? invertHomingZ,
    double? homingFeed,
    double? homingSeek,
    double? maxTravelX,
    double? maxTravelY,
    double? maxTravelZ,
    double? maxRateX,
    double? maxRateY,
    double? maxRateZ,
    bool? useLaserMode,
  }) {
    return MachineProfile(
      name: name ?? this.name,
      bedWidthMm: bedWidthMm ?? this.bedWidthMm,
      bedHeightMm: bedHeightMm ?? this.bedHeightMm,
      zTravelMm: zTravelMm ?? this.zTravelMm,
      originX: originX ?? this.originX,
      originY: originY ?? this.originY,
      originZ: originZ ?? this.originZ,
      laserMaxS: laserMaxS ?? this.laserMaxS,
      jogFeed: jogFeed ?? this.jogFeed,
      serialBaud: serialBaud ?? this.serialBaud,
      wifiHost: wifiHost ?? this.wifiHost,
      wifiTcpPort: wifiTcpPort ?? this.wifiTcpPort,
      wifiWsUrl: wifiWsUrl ?? this.wifiWsUrl,
      softLimits: softLimits ?? this.softLimits,
      hardLimits: hardLimits ?? this.hardLimits,
      homingEnabled: homingEnabled ?? this.homingEnabled,
      invertHomingX: invertHomingX ?? this.invertHomingX,
      invertHomingY: invertHomingY ?? this.invertHomingY,
      invertHomingZ: invertHomingZ ?? this.invertHomingZ,
      homingFeed: homingFeed ?? this.homingFeed,
      homingSeek: homingSeek ?? this.homingSeek,
      maxTravelX: maxTravelX ?? this.maxTravelX,
      maxTravelY: maxTravelY ?? this.maxTravelY,
      maxTravelZ: maxTravelZ ?? this.maxTravelZ,
      maxRateX: maxRateX ?? this.maxRateX,
      maxRateY: maxRateY ?? this.maxRateY,
      maxRateZ: maxRateZ ?? this.maxRateZ,
      useLaserMode: useLaserMode ?? this.useLaserMode,
    );
  }

  int get homingDirMask =>
      (invertHomingX ? 1 : 0) |
      (invertHomingY ? 2 : 0) |
      (invertHomingZ ? 4 : 0);

  double get effectiveBedOriginX => originX.clamp(0, bedWidthMm).toDouble();
  double get effectiveBedOriginY => originY.clamp(0, bedHeightMm).toDouble();

  Map<String, dynamic> toJson() => {
        'version': 1,
        'name': name,
        'bedWidthMm': bedWidthMm,
        'bedHeightMm': bedHeightMm,
        'zTravelMm': zTravelMm,
        'originX': originX,
        'originY': originY,
        'originZ': originZ,
        'laserMaxS': laserMaxS,
        'jogFeed': jogFeed,
        'serialBaud': serialBaud,
        'wifiHost': wifiHost,
        'wifiTcpPort': wifiTcpPort,
        'wifiWsUrl': wifiWsUrl,
        'softLimits': softLimits,
        'hardLimits': hardLimits,
        'homingEnabled': homingEnabled,
        'homingDirMask': homingDirMask,
        'homingFeed': homingFeed,
        'homingSeek': homingSeek,
        'maxTravelX': maxTravelX,
        'maxTravelY': maxTravelY,
        'maxTravelZ': maxTravelZ,
        'maxRateX': maxRateX,
        'maxRateY': maxRateY,
        'maxRateZ': maxRateZ,
        'useLaserMode': useLaserMode,
      };

  factory MachineProfile.fromJson(Map<String, dynamic> json) {
    double d(String key, double fallback) =>
        (json[key] as num?)?.toDouble() ?? fallback;
    int i(String key, int fallback) =>
        (json[key] as num?)?.toInt() ?? fallback;
    bool b(String key, bool fallback) =>
        json[key] as bool? ?? fallback;
    final mask = i('homingDirMask', 0);
    return MachineProfile(
      name: json['name'] as String? ?? 'Feungsake F90 · MKS DLC32 V2',
      bedWidthMm: d('bedWidthMm', 400),
      bedHeightMm: d('bedHeightMm', 400),
      zTravelMm: d('zTravelMm', 100),
      originX: d('originX', 0),
      originY: d('originY', 0),
      originZ: d('originZ', 0),
      laserMaxS: i('laserMaxS', 1000),
      jogFeed: i('jogFeed', 1000),
      serialBaud: i('serialBaud', 115200),
      wifiHost: json['wifiHost'] as String? ?? '192.168.4.1',
      wifiTcpPort: i('wifiTcpPort', 8080),
      wifiWsUrl: json['wifiWsUrl'] as String? ?? 'ws://192.168.4.1:81/',
      softLimits: b('softLimits', false),
      hardLimits: b('hardLimits', false),
      homingEnabled: b('homingEnabled', false),
      invertHomingX: mask & 1 != 0,
      invertHomingY: mask & 2 != 0,
      invertHomingZ: mask & 4 != 0,
      homingFeed: d('homingFeed', 200),
      homingSeek: d('homingSeek', 3000),
      maxTravelX: d('maxTravelX', 400),
      maxTravelY: d('maxTravelY', 400),
      maxTravelZ: d('maxTravelZ', 100),
      maxRateX: d('maxRateX', 8000),
      maxRateY: d('maxRateY', 8000),
      maxRateZ: d('maxRateZ', 600),
      useLaserMode: b('useLaserMode', true),
    );
  }

  String encode() => jsonEncode(toJson());

  static MachineProfile decode(String? value) {
    if (value == null || value.isEmpty) return const MachineProfile();
    try {
      final map = jsonDecode(value) as Map<String, dynamic>;
      return MachineProfile.fromJson(map);
    } catch (_) {
      return const MachineProfile();
    }
  }
}
