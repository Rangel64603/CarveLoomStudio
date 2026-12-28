import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../../models/grbl_status.dart';
import 'machine_transport.dart';

/// Local GRBL simulator used for demos, training and UI tests. It never opens
/// a port or a network socket.
class SimulatorTransport extends StreamingTransport {
  SimulatorTransport();

  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();
  final StringBuffer _commands = StringBuffer();
  MachinePosition _position = const MachinePosition(50, 50, 0);
  bool _alarm = false;
  bool _laserOn = false;
  double _feed = 0;
  double _spindle = 0;
  bool _homing = false;

  @override
  TransportKind get kind => TransportKind.simulator;

  @override
  String get label => 'GRBL simulator';

  @override
  Stream<Uint8List> get data => _controller.stream;

  @override
  Future<void> connect() async {
    Timer(const Duration(milliseconds: 250), () {
      _emit("Grbl 1.1f [\$' for help]\r\n");
    });
  }

  @override
  Future<void> write(List<int> bytes) async {
    _commands.write(latin1.decode(bytes));
    _drain();
  }

  @override
  Future<void> onClose() async {
    if (!_controller.isClosed) await _controller.close();
  }

  void _emit(String text) {
    if (!_controller.isClosed) {
      _controller.add(Uint8List.fromList(latin1.encode(text)));
    }
  }

  void _drain() {
    var text = _commands.toString();
    while (text.isNotEmpty) {
      final newline = text.indexOf('\n');
      final control = text.indexOf(RegExp('[?!~\u0018]'));
      if (control >= 0 && (newline < 0 || control < newline)) {
        final char = text[control];
        text = text.replaceRange(control, control + 1, '');
        if (char == '?') {
          _emit(_status());
        } else {
          _handleRealtime(char);
        }
        continue;
      }
      if (newline < 0) break;
      final line = text.substring(0, newline).trim();
      text = text.substring(newline + 1);
      _handleLine(line);
    }
    _commands
      ..clear()
      ..write(text);
  }

  void _handleRealtime(String char) {
    if (char == '\u0018') {
      _alarm = false;
      _feed = 0;
      _laserOn = false;
      _homing = false;
      _emit('Grbl 1.1f [\'\$\' for help]\r\n');
    } else {
      _emit('ok\r\n');
    }
  }

  String _status() {
    final state = _homing
        ? 'Home'
        : _alarm
            ? 'Alarm'
            : (_feed > 0 || _homing)
                ? 'Run'
                : 'Idle';
    return '<$state|MPos:${_position.x.toStringAsFixed(3)},${_position.y.toStringAsFixed(3)},${_position.z.toStringAsFixed(3)}|FS:${_feed.toStringAsFixed(0)},${_spindle.toStringAsFixed(0)}|Pn:${_laserOn ? '' : ''}>\r\n';
  }

  void _reply(String? error) {
    _emit(error == null ? 'ok\r\n' : 'error:$error\r\n');
  }

  void _handleLine(String line) {
    if (line.isEmpty) return;
    if (line == r'$$') {
      for (final setting in const [
        r'$0=10',
        r'$1=25',
        r'$20=0',
        r'$21=0',
        r'$22=0',
        r'$23=0',
        r'$24=200.000',
        r'$25=3000.000',
        r'$30=1000',
        r'$32=1',
        r'$100=80.000',
        r'$101=80.000',
        r'$102=80.000',
        r'$110=8000.000',
        r'$111=8000.000',
        r'$112=600.000',
        r'$130=400.000',
        r'$131=400.000',
        r'$132=100.000',
      ]) {
        _emit('$setting\r\n');
      }
      _reply(null);
      return;
    }
    if (line == r'$I') {
      _emit('[VER:1.1f.CarveLoomSim]\r\n');
      _emit('[OPT:V,15,128]\r\n');
      _reply(null);
      return;
    }
    if (line == r'$H') {
      if (_alarm) {
        _emit('ALARM:9\r\n');
        _reply('9');
        return;
      }
      _homing = true;
      _emit('ok\r\n');
      Timer(const Duration(milliseconds: 500), () {
        _position = const MachinePosition(0, 0, 0);
        _homing = false;
        _feed = 0;
      });
      return;
    }
    if (line == r'$X') {
      _alarm = false;
      _reply(null);
      return;
    }
    if (line.startsWith(r'$J=')) {
      final parts = line.substring(3).split(' ');
      var x = _position.x;
      var y = _position.y;
      var z = _position.z;
      for (final part in parts) {
        if (part.startsWith('X')) x += double.tryParse(part.substring(1)) ?? 0;
        if (part.startsWith('Y')) y += double.tryParse(part.substring(1)) ?? 0;
        if (part.startsWith('Z')) z += double.tryParse(part.substring(1)) ?? 0;
        if (part.startsWith('F')) _feed = double.tryParse(part.substring(1)) ?? 0;
      }
      _position = MachinePosition(
        x.clamp(0, 400).toDouble(),
        y.clamp(0, 400).toDouble(),
        z.clamp(0, 100).toDouble(),
      );
      _reply(null);
      return;
    }
    if (line.startsWith(r'$')) {
      _reply(null);
      return;
    }
    if (line == 'M5') {
      _laserOn = false;
      _spindle = 0;
      _reply(null);
      return;
    }
    if (line.startsWith('M3') || line.startsWith('M4')) {
      final s = RegExp(r'S([0-9.]+)').firstMatch(line);
      _spindle = double.tryParse(s?.group(1) ?? '0') ?? 0;
      _laserOn = _spindle > 0;
      _reply(null);
      return;
    }
    if (line.startsWith('G0') ||
        line.startsWith('G1') ||
        line.startsWith('G2') ||
        line.startsWith('G3')) {
      var x = _position.x;
      var y = _position.y;
      var z = _position.z;
      final xm = RegExp(r'X(-?[0-9.]+)').firstMatch(line);
      final ym = RegExp(r'Y(-?[0-9.]+)').firstMatch(line);
      final zm = RegExp(r'Z(-?[0-9.]+)').firstMatch(line);
      final fm = RegExp(r'F(-?[0-9.]+)').firstMatch(line);
      final sm = RegExp(r'S(-?[0-9.]+)').firstMatch(line);
      if (xm != null) x = double.tryParse(xm.group(1)!) ?? x;
      if (ym != null) y = double.tryParse(ym.group(1)!) ?? y;
      if (zm != null) z = double.tryParse(zm.group(1)!) ?? z;
      if (fm != null) _feed = double.tryParse(fm.group(1)!) ?? _feed;
      if (sm != null) _spindle = double.tryParse(sm.group(1)!) ?? _spindle;
      _position = MachinePosition(
        x.clamp(0, 400).toDouble(),
        y.clamp(0, 400).toDouble(),
        z.clamp(0, 100).toDouble(),
      );
      if (line.startsWith('G0')) {
        _feed = 0;
      } else {
        _feed = _feed == 0 ? 1000 : _feed;
      }
      if (sm != null && _spindle > 0) _laserOn = true;
      Timer(const Duration(milliseconds: 80), () {
        _feed = 0;
      });
      Timer(const Duration(milliseconds: 20), () {
        _reply(null);
      });
      return;
    }
    if (line.startsWith('G10') || line.startsWith('G92')) {
      _reply(null);
      return;
    }
    if (line.startsWith('G28') || line.startsWith('G21') || line.startsWith('G90') || line.startsWith('G94')) {
      _reply(null);
      return;
    }
    if (line.startsWith('G')) {
      _reply(null);
      return;
    }
    if (line == 'M114') {
      _emit('X:${_position.x.toStringAsFixed(3)} Y:${_position.y.toStringAsFixed(3)} Z:${_position.z.toStringAsFixed(3)}\r\n');
      _reply(null);
      return;
    }
    _reply(null);
  }
}
