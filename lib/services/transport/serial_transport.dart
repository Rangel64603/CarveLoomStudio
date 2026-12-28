import 'dart:async';
import 'dart:typed_data';

import 'package:platform_serial/platform_serial.dart';

import '../../models/grbl_status.dart';
import 'machine_transport.dart';

/// USB / UART serial transport for Windows, Linux, macOS and Android.
///
/// On Android this is USB Host serial (CDC, CH340, CP210x, FTDI, PL2303).
class SerialTransport extends StreamingTransport {
  SerialTransport(this.portName, {this.baudRate = 115200});

  final String portName;
  final int baudRate;
  final SerialManager _manager = SerialManager();

  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();
  SerialPort? _port;
  StreamSubscription<Uint8List>? _subscription;
  StreamSubscription<SerialError>? _errorSubscription;

  @override
  TransportKind get kind => TransportKind.serial;

  @override
  String get label => '$portName @ $baudRate';

  @override
  Stream<Uint8List> get data => _controller.stream;

  @override
  Future<void> connect() async {
    final port = await _manager.openPortFromConfig(
      SerialConfig(
        portName: portName,
        baudRate: baudRate,
        dataBits: 8,
        stopBits: SerialStopBits.one,
        parity: SerialParity.none,
        flowControl: SerialFlowControl.none,
        readTimeout: const Duration(seconds: 5),
        writeTimeout: const Duration(seconds: 5),
      ),
    );
    _port = port;
    _subscription = port.dataStream.listen(
      _controller.add,
      onError: (Object error, StackTrace stack) {
        _controller.addError(error, stack);
      },
    );
    _errorSubscription = port.errorStream.listen((error) {
      if (!_controller.isClosed) {
        _controller.addError(TransportException(error.message));
      }
    });
  }

  @override
  Future<void> write(List<int> bytes) async {
    final port = _port;
    if (port == null) throw const TransportException('Serial port is closed');
    await port.write(Uint8List.fromList(bytes));
  }

  @override
  Future<void> onClose() async {
    await _subscription?.cancel();
    await _errorSubscription?.cancel();
    _subscription = null;
    _errorSubscription = null;
    if (_port != null) {
      try {
        await _manager.closePort(portName);
      } catch (_) {
        // The cable may already be gone.
      }
    }
    _port = null;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
