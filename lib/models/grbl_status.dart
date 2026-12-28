class MachinePosition {
  const MachinePosition(this.x, this.y, this.z);

  static const zero = MachinePosition(0, 0, 0);

  final double x;
  final double y;
  final double z;

  MachinePosition copyWith({double? x, double? y, double? z}) =>
      MachinePosition(x ?? this.x, y ?? this.y, z ?? this.z);

  @override
  String toString() => 'X${x.toStringAsFixed(2)} Y${y.toStringAsFixed(2)} Z${z.toStringAsFixed(2)}';
}

enum MachineRunState {
  unknown,
  idle,
  run,
  hold,
  jog,
  alarm,
  door,
  check,
  home,
  sleep,
  config,
  tool,
}

class GrblStatus {
  const GrblStatus({
    required this.raw,
    required this.state,
    required this.machinePosition,
    this.workPosition,
    this.feed = 0,
    this.spindle = 0,
    this.pins = '',
  });

  final String raw;
  final MachineRunState state;
  final MachinePosition machinePosition;
  final MachinePosition? workPosition;
  final double feed;

  /// GRBL spindle/PWM value (field 2 of `FS`).
  final double spindle;
  final String pins;

  static const Map<String, MachineRunState> _states = {
    'idle': MachineRunState.idle,
    'run': MachineRunState.run,
    'hold': MachineRunState.hold,
    'jog': MachineRunState.jog,
    'alarm': MachineRunState.alarm,
    'door': MachineRunState.door,
    'check': MachineRunState.check,
    'home': MachineRunState.home,
    'sleep': MachineRunState.sleep,
    'config': MachineRunState.config,
    'tool': MachineRunState.tool,
  };

  static GrblStatus? parse(String inner) {
    if (inner.isEmpty) return null;
    final fields = inner.split('|');
    final rawState = fields.first.split(':').first.toLowerCase();
    final state = _states[rawState] ?? MachineRunState.unknown;
    MachinePosition? mpos;
    MachinePosition? wpos;
    double feed = 0;
    double spindle = 0;
    String pins = '';
    for (final field in fields.skip(1)) {
      final split = field.indexOf(':');
      if (split < 0) continue;
      final name = field.substring(0, split);
      final value = field.substring(split + 1);
      switch (name) {
        case 'MPos':
          mpos = _position(value);
        case 'WPos':
          wpos = _position(value);
        case 'FS':
          final values = value.split(',');
          if (values.isNotEmpty) {
            feed = double.tryParse(values[0]) ?? 0;
          }
          if (values.length > 1) {
            spindle = double.tryParse(values[1]) ?? 0;
          }
        case 'Pn':
          pins = value;
        default:
          break;
      }
    }
    if (mpos == null && wpos == null) return null;
    return GrblStatus(
      raw: inner,
      state: state,
      machinePosition: mpos ?? wpos!,
      workPosition: wpos,
      feed: feed,
      spindle: spindle,
      pins: pins,
    );
  }

  static MachinePosition? _position(String value) {
    final parts = value.split(',');
    if (parts.length < 3) return null;
    final x = double.tryParse(parts[0]);
    final y = double.tryParse(parts[1]);
    final z = double.tryParse(parts[2]);
    if (x == null || y == null || z == null) return null;
    return MachinePosition(x, y, z);
  }
}

class TransportException implements Exception {
  const TransportException(this.message);

  final String message;

  @override
  String toString() => message;
}
