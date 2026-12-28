import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:platform_serial/platform_serial.dart';
import 'package:universal_ble/universal_ble.dart';

import '../models/grbl_status.dart';
import '../models/job_models.dart';
import '../models/machine_profile.dart';
import 'transport/ble_transport.dart';
import 'transport/machine_transport.dart';
import 'transport/serial_transport.dart';
import 'transport/simulator_transport.dart';
import 'transport/wifi_transport.dart';

enum ConnectionPhase { disconnected, connecting, connected, error }

class JobCanceled implements Exception {
  const JobCanceled();
}

class MachineCommandError implements Exception {
  const MachineCommandError(this.message);

  final String message;

  @override
  String toString() => message;
}

class MachineController extends ChangeNotifier {
  MachineController({required MachineProfile Function() profileProvider})
      : _profileProvider = profileProvider;

  final MachineProfile Function() _profileProvider;

  MachineTransport? _transport;
  StreamSubscription<Uint8List>? _dataSubscription;
  Timer? _pollTimer;
  String _rx = '';

  ConnectionPhase _phase = ConnectionPhase.disconnected;
  String? _connectionError;
  String? _lastError;
  TransportKind? _kind;
  GrblStatus? _status;
  String? _firmware;
  final List<String> _console = [];

  // Manual command queue (window 1).
  final Queue<_ManualPending> _manualQueue = Queue<_ManualPending>();
  _ManualPending? _manualInFlight;

  // Streaming job state. GRBL has a 128-byte receive buffer; keep under 120.
  bool _jobActive = false;
  List<String> _jobLines = const [];
  int _jobNext = 0;
  int _jobAcked = 0;
  int _jobOutstandingBytes = 0;
  final Queue<int> _jobInFlightLengths = Queue<int>();
  Completer<void>? _jobCompleter;
  String? _jobError;
  int _jobNotifyAt = 0;
  static const int _jobBufferBytes = 120;

  // Device discovery.
  List<SerialPortInfo> _serialPorts = const [];
  List<BleDeviceEntry> _bleDevices = const [];
  bool _scanning = false;
  StreamSubscription<BleDevice>? _bleScanSubscription;
  Timer? _bleScanTimer;

  Future<void> _writeChain = Future<void>.value();

  ConnectionPhase get phase => _phase;
  bool get isConnected => _phase == ConnectionPhase.connected;
  bool get isConnecting => _phase == ConnectionPhase.connecting;
  String? get connectionError => _connectionError;
  String? get lastError => _lastError;
  TransportKind? get kind => _kind;
  String get deviceLabel => _transport?.label ?? '';
  GrblStatus? get status => _status;
  MachinePosition get position => _status?.machinePosition ?? MachinePosition.zero;
  MachineRunState get runState => _status?.state ?? MachineRunState.unknown;
  String? get firmware => _firmware;
  List<String> get console => List.unmodifiable(_console);
  List<SerialPortInfo> get serialPortInfos => List.unmodifiable(_serialPorts);
  List<String> get serialPorts => List.unmodifiable(
        _serialPorts.map((port) => port.portName),
      );
  List<BleDeviceEntry> get bleDevices => List.unmodifiable(_bleDevices);
  bool get isScanning => _scanning;
  bool get jobActive => _jobActive;
  int get jobTotal => _jobLines.length;
  int get jobAcked => _jobAcked;
  String? get jobError => _jobError;
  double get jobProgress =>
      _jobLines.isEmpty ? 0 : (_jobAcked / _jobLines.length).clamp(0, 1);

  void clearError() {
    _lastError = null;
    notifyListeners();
  }

  Future<void> connectSerial(String portName, {int? baudRate}) async {
    final profile = _profileProvider();
    await _open(
      SerialTransport(portName, baudRate: baudRate ?? profile.serialBaud),
    );
  }

  Future<void> connectWifiTcp(String host, int port) async {
    await _open(WifiTcpTransport(host, port));
  }

  Future<void> connectWifiWebSocket(String url) async {
    await _open(WifiWebSocketTransport(url));
  }

  Future<void> connectBle(BleDeviceEntry entry) async {
    await _open(BleTransport(entry));
  }

  Future<void> connectSimulator() async {
    await _open(SimulatorTransport());
  }

  Future<void> _open(MachineTransport transport) async {
    if (_phase == ConnectionPhase.connecting || _jobActive) {
      throw const MachineCommandError('Machine is busy');
    }
    await disconnect(silent: true);
    _phase = ConnectionPhase.connecting;
    _connectionError = null;
    _lastError = null;
    _kind = transport.kind;
    _transport = transport;
    _rx = '';
    _status = null;
    notifyListeners();

    _dataSubscription = transport.data.listen(
      _onBytes,
      onError: _onTransportError,
      onDone: _onTransportDone,
      cancelOnError: false,
    );
    try {
      await transport.connect();
      _phase = ConnectionPhase.connected;
      _startPolling();
      unawaited(_writeRaw('?'));
      notifyListeners();
    } catch (error) {
      _connectionError = error.toString();
      _phase = ConnectionPhase.error;
      await _dataSubscription?.cancel();
      _dataSubscription = null;
      await transport.close();
      _transport = null;
      notifyListeners();
    }
  }

  Future<void> disconnect({bool silent = false}) async {
    final hadTransport = _transport != null;
    _pollTimer?.cancel();
    _pollTimer = null;
    final active = _transport;
    _transport = null;
    _phase = ConnectionPhase.disconnected;
    _status = null;
    _kind = null;
    _rx = '';
    _abortJob(const MachineCommandError('Disconnected'), notify: false);
    _manualQueue.clear();
    final manual = _manualInFlight;
    _manualInFlight = null;
    if (manual != null && !manual.completer.isCompleted) {
      manual.completer.completeError(
        const TransportException('Disconnected'),
      );
    }
    await _dataSubscription?.cancel();
    _dataSubscription = null;
    if (active != null) {
      try {
        await active.close();
      } catch (_) {
        // Ignore close errors.
      }
    }
    if (hadTransport && !silent) notifyListeners();
  }

  void _onTransportError(Object error, StackTrace stack) {
    _connectionError = error.toString();
    _lastError = error.toString();
    if (_phase == ConnectionPhase.connected) {
      unawaited(disconnect(silent: true));
    }
    notifyListeners();
  }

  void _onTransportDone() {
    if (_phase == ConnectionPhase.connected ||
        _phase == ConnectionPhase.connecting) {
      unawaited(disconnect(silent: true));
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_phase == ConnectionPhase.connected) {
        unawaited(_writeRaw('?'));
      }
    });
  }

  Future<void> _writeBytes(List<int> bytes) {
    final completer = Completer<void>();
    _writeChain = _writeChain.catchError((Object _) {}).then((_) async {
      try {
        final transport = _transport;
        if (transport == null) {
          throw const TransportException('No machine connection');
        }
        await transport.write(bytes);
        if (!completer.isCompleted) completer.complete();
      } catch (error, stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      }
    });
    return completer.future;
  }

  Future<void> _writeRaw(String text) => _writeBytes(latin1.encode(text));

  Future<void> _writeLine(String line) => _writeRaw('$line\n');

  // ---------------------------------------------------------------------------
  // Receive parser
  // ---------------------------------------------------------------------------

  void _onBytes(Uint8List bytes) {
    _rx += latin1.decode(bytes, allowInvalid: true);
    // GRBL status reports can arrive without a trailing newline. Pull them out
    // first so they never block normal line responses.
    while (true) {
      final start = _rx.indexOf('<');
      if (start < 0) break;
      final end = _rx.indexOf('>', start);
      if (end < 0) break;
      final inner = _rx.substring(start + 1, end);
      _rx = _rx.substring(0, start) + _rx.substring(end + 1);
      final parsed = GrblStatus.parse(inner);
      if (parsed != null) {
        _status = parsed;
        notifyListeners();
      }
    }
    while (true) {
      final newline = _rx.indexOf('\n');
      if (newline < 0) break;
      final line = _rx.substring(0, newline).trim();
      _rx = _rx.substring(newline + 1);
      if (line.isNotEmpty) _handleLine(line);
    }
  }

  void _handleLine(String line) {
    if (line.startsWith('[VER:')) {
      _firmware = line;
    }
    if (line == 'ok') {
      _onOk();
      return;
    }
    if (line.startsWith('error:')) {
      _onGrblError(line);
      return;
    }
    if (line.startsWith('ALARM:')) {
      _lastError = line;
      _addConsole('< $line');
      notifyListeners();
      return;
    }
    _addConsole('< $line');
    notifyListeners();
  }

  void _addConsole(String line) {
    _console.add(line);
    if (_console.length > 200) {
      _console.removeRange(0, _console.length - 200);
    }
  }

  void _onOk() {
    if (_jobActive) {
      if (_jobInFlightLengths.isEmpty) return;
      _jobOutstandingBytes -= _jobInFlightLengths.removeFirst();
      _jobAcked++;
      final total = _jobLines.length;
      if (_jobAcked == total && _jobNext == total) {
        _jobActive = false;
        _jobOutstandingBytes = 0;
        _jobError = null;
        final completer = _jobCompleter;
        _jobCompleter = null;
        if (completer != null && !completer.isCompleted) completer.complete();
        notifyListeners();
      } else {
        _pumpJob();
        if (_jobAcked >= _jobNotifyAt) {
          _jobNotifyAt = _jobAcked + 20;
          notifyListeners();
        }
      }
      return;
    }
    final manual = _manualInFlight;
    if (manual != null) {
      _manualInFlight = null;
      if (!manual.completer.isCompleted) manual.completer.complete();
      _pumpManual();
    }
  }

  void _onGrblError(String line) {
    _lastError = line;
    _addConsole('< $line');
    if (_jobActive) {
      _abortJob(MachineCommandError(line));
      unawaited(_writeBytes(const [0x18]));
      return;
    }
    final manual = _manualInFlight;
    if (manual != null) {
      _manualInFlight = null;
      if (!manual.completer.isCompleted) {
        manual.completer.completeError(MachineCommandError(line));
      }
      _pumpManual();
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Manual commands
  // ---------------------------------------------------------------------------

  Future<void> sendCommand(String command) async {
    if (_jobActive) {
      throw const MachineCommandError('A job is running');
    }
    if (_phase != ConnectionPhase.connected) {
      throw const MachineCommandError('Not connected');
    }
    final completer = Completer<void>();
    _manualQueue.add(_ManualPending(command, completer));
    _pumpManual();
    return completer.future;
  }

  void _pumpManual() {
    if (_manualInFlight != null ||
        _manualQueue.isEmpty ||
        _phase != ConnectionPhase.connected ||
        _jobActive) {
      return;
    }
    final pending = _manualQueue.removeFirst();
    _manualInFlight = pending;
    _addConsole('> ${pending.command}');
    unawaited(
      _writeLine(pending.command).catchError((Object error, StackTrace stack) {
        _manualInFlight = null;
        if (!pending.completer.isCompleted) {
          pending.completer.completeError(error, stack);
        }
        _pumpManual();
      }),
    );
  }

  Future<void> runConsoleCommand(String command) async {
    final trimmed = command.trim();
    if (trimmed.isEmpty) return;
    await sendCommand(trimmed);
  }

  Future<void> jog(String axis, double delta) async {
    final profile = _profileProvider();
    final feed = axis == 'Z' ? profile.maxRateZ.clamp(50, 3000).toInt() : profile.jogFeed;
    await sendCommand(
      '\$J=G91 G21 $axis${delta.toStringAsFixed(3)} F$feed',
    );
  }

  Future<void> home() async {
    await sendCommand(r'$H');
  }

  Future<void> unlock() async {
    await sendCommand(r'$X');
  }

  Future<void> readGrblSettings() async {
    await sendCommand(r'$$');
  }

  Future<void> applyLimitSettings(MachineProfile profile) async {
    final commands = <String>[
      '\$20=${profile.softLimits ? 1 : 0}',
      '\$21=${profile.hardLimits ? 1 : 0}',
      '\$22=${profile.homingEnabled ? 1 : 0}',
      '\$23=${profile.homingDirMask}',
      '\$24=${profile.homingFeed.toStringAsFixed(3)}',
      '\$25=${profile.homingSeek.toStringAsFixed(3)}',
      '\$130=${profile.maxTravelX.toStringAsFixed(3)}',
      '\$131=${profile.maxTravelY.toStringAsFixed(3)}',
      '\$132=${profile.maxTravelZ.toStringAsFixed(3)}',
      '\$110=${profile.maxRateX.toStringAsFixed(3)}',
      '\$111=${profile.maxRateY.toStringAsFixed(3)}',
      '\$112=${profile.maxRateZ.toStringAsFixed(3)}',
      '\$32=${profile.useLaserMode ? 1 : 0}',
    ];
    for (final command in commands) {
      await sendCommand(command);
    }
  }

  Future<void> moveTo(MachinePosition position) async {
    await sendCommand(
      'G0 X${position.x.toStringAsFixed(3)} Y${position.y.toStringAsFixed(3)} Z${position.z.toStringAsFixed(3)}',
    );
  }

  Future<void> moveToOrigin(MachineProfile profile) async {
    await moveTo(
      MachinePosition(profile.originX, profile.originY, profile.originZ),
    );
  }

  Future<void> laserOn(int s) async {
    await sendCommand('M3 S$s');
  }

  Future<void> laserOff() async {
    await sendCommand('M5');
  }

  Future<void> feedHold() => _writeRealtime('!');

  Future<void> resume() => _writeRealtime('~');

  Future<void> _writeRealtime(String char) async {
    if (_phase != ConnectionPhase.connected) {
      throw const MachineCommandError('Not connected');
    }
    await _writeRaw(char);
  }

  Future<void> softReset() async {
    if (_phase != ConnectionPhase.connected) return;
    if (_jobActive) {
      _abortJob(const JobCanceled());
    }
    _manualQueue.clear();
    final manual = _manualInFlight;
    _manualInFlight = null;
    if (manual != null && !manual.completer.isCompleted) {
      manual.completer.completeError(const JobCanceled());
    }
    await _writeBytes(const [0x18]);
    Timer(const Duration(milliseconds: 700), () {
      if (_phase == ConnectionPhase.connected) unawaited(_writeRaw('?'));
    });
  }

  // ---------------------------------------------------------------------------
  // Jobs
  // ---------------------------------------------------------------------------

  Future<void> sendJob(GcodeJob job) async {
    if (_phase != ConnectionPhase.connected) {
      throw const MachineCommandError('Not connected');
    }
    if (_jobActive) {
      throw const MachineCommandError('A job is already running');
    }
    if (_manualInFlight != null || _manualQueue.isNotEmpty) {
      throw const MachineCommandError('Machine is busy');
    }
    final lines = job.lines
        .map((line) => line.trimRight())
        .where((line) => line.isNotEmpty && !line.startsWith(';'))
        .toList(growable: false);
    if (lines.isEmpty) {
      throw const MachineCommandError('The job has no executable lines');
    }
    _jobLines = lines;
    _jobNext = 0;
    _jobAcked = 0;
    _jobOutstandingBytes = 0;
    _jobInFlightLengths.clear();
    _jobError = null;
    _jobNotifyAt = 0;
    _jobActive = true;
    final completer = Completer<void>();
    _jobCompleter = completer;
    notifyListeners();
    _pumpJob();
    return completer.future;
  }

  void _pumpJob() {
    if (!_jobActive) return;
    while (_jobNext < _jobLines.length) {
      final line = _jobLines[_jobNext];
      final bytes = utf8.encode('$line\n').length;
      if (_jobOutstandingBytes > 0 &&
          _jobOutstandingBytes + bytes > _jobBufferBytes) {
        break;
      }
      _jobNext++;
      _jobOutstandingBytes += bytes;
      _jobInFlightLengths.add(bytes);
      unawaited(
        _writeLine(line).catchError((Object error, StackTrace stack) {
          _abortJob(MachineCommandError(error.toString()));
        }),
      );
    }
  }

  void _abortJob(Object error, {bool notify = true}) {
    if (!_jobActive) return;
    _jobActive = false;
    _jobError = error.toString();
    _jobInFlightLengths.clear();
    _jobOutstandingBytes = 0;
    final completer = _jobCompleter;
    _jobCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.completeError(error);
    }
    if (notify) notifyListeners();
  }

  Future<void> cancelJob() async {
    if (!_jobActive) return;
    _abortJob(const JobCanceled());
    await _writeBytes(const [0x18]);
    Timer(const Duration(milliseconds: 700), () {
      if (_phase == ConnectionPhase.connected) unawaited(_writeRaw('?'));
    });
  }

  // ---------------------------------------------------------------------------
  // Discovery
  // ---------------------------------------------------------------------------

  Future<void> scanSerialPorts() async {
    _scanning = true;
    notifyListeners();
    try {
      final ports = await SerialManager().getAvailablePorts();
      _serialPorts = ports
        ..sort((a, b) => a.portName.compareTo(b.portName));
    } catch (error) {
      _connectionError = error.toString();
      _serialPorts = const [];
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  Future<void> scanBleDevices() async {
    if (_scanning) return;
    _scanning = true;
    _bleDevices = const [];
    _connectionError = null;
    notifyListeners();
    StreamSubscription<BleDevice>? subscription;
    try {
      await UniversalBle.requestPermissions(withAndroidFineLocation: false);
      var availability = await UniversalBle.getBluetoothAvailabilityState();
      if (availability == AvailabilityState.poweredOff &&
          (Platform.isAndroid || Platform.isWindows || Platform.isLinux)) {
        await UniversalBle.enableBluetooth();
        await Future<void>.delayed(const Duration(milliseconds: 700));
        availability = await UniversalBle.getBluetoothAvailabilityState();
      }
      if (availability != AvailabilityState.poweredOn) {
        throw const TransportException('Bluetooth is off');
      }
      subscription = UniversalBle.scanStream.listen((device) {
        final merged = <String, BleDeviceEntry>{
          for (final entry in _bleDevices) entry.id: entry,
        };
        merged[device.deviceId] = BleDeviceEntry(
          name: (device.name?.trim().isNotEmpty == true)
              ? device.name!.trim()
              : 'BLE device',
          id: device.deviceId,
          rssi: device.rssi ?? -127,
        );
        _bleDevices = merged.values.toList()
          ..sort((a, b) => b.rssi.compareTo(a.rssi));
        notifyListeners();
      });
      _bleScanSubscription = subscription;
      await UniversalBle.startScan(skipDuplicates: true);
      _bleScanTimer?.cancel();
      _bleScanTimer = Timer(const Duration(seconds: 8), () {
        unawaited(stopScan());
      });
    } catch (error) {
      await subscription?.cancel();
      _bleScanSubscription = null;
      _bleScanTimer?.cancel();
      _connectionError = error.toString();
      _scanning = false;
      notifyListeners();
    }
  }

  Future<void> stopScan() async {
    _bleScanTimer?.cancel();
    _bleScanTimer = null;
    try {
      await UniversalBle.stopScan();
    } catch (_) {
      // Ignore.
    }
    await _bleScanSubscription?.cancel();
    _bleScanSubscription = null;
    _scanning = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _bleScanSubscription?.cancel();
    _bleScanTimer?.cancel();
    unawaited(disconnect(silent: true));
    super.dispose();
  }
}

class _ManualPending {
  _ManualPending(this.command, this.completer);

  final String command;
  final Completer<void> completer;
}
