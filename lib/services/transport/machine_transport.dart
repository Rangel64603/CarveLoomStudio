import 'dart:typed_data';

enum TransportKind { serial, wifiTcp, wifiWs, ble, simulator }

abstract class MachineTransport {
  Stream<Uint8List> get data;
  TransportKind get kind;
  String get label;
  bool get isOpen;

  Future<void> connect();
  Future<void> write(List<int> bytes);
  Future<void> close();
}

Future<void> _noop() async {}

/// Small base class that keeps a broadcast stream and a closed flag.
abstract class StreamingTransport implements MachineTransport {
  bool _closed = false;

  @override
  bool get isOpen => !_closed;

  @override
  Future<void> close() async {
    _closed = true;
    await onClose();
  }

  Future<void> onClose() async {}

  @override
  Future<void> write(List<int> bytes) async => _noop();
}
