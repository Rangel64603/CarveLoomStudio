import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../models/grbl_status.dart';
import 'machine_transport.dart';

/// Raw TCP (GRBL telnet, usually MKS DLC32 port 8080 or FluidNC port 23).
class WifiTcpTransport extends StreamingTransport {
  WifiTcpTransport(this.host, this.port);

  final String host;
  final int port;

  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();
  Socket? _socket;
  StreamSubscription<Uint8List>? _subscription;

  @override
  TransportKind get kind => TransportKind.wifiTcp;

  @override
  String get label => '$host:$port (TCP)';

  @override
  Stream<Uint8List> get data => _controller.stream;

  @override
  Future<void> connect() async {
    final socket = await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 8),
    );
    socket.setOption(SocketOption.tcpNoDelay, true);
    _socket = socket;
    _subscription = socket.listen(
      _controller.add,
      onError: (Object error, StackTrace stack) {
        _controller.addError(error, stack);
      },
      onDone: () {
        if (!_controller.isClosed) {
          _controller.close();
        }
      },
      cancelOnError: false,
    );
  }

  @override
  Future<void> write(List<int> bytes) async {
    _socket?.add(bytes);
    await _socket?.flush();
  }

  @override
  Future<void> onClose() async {
    await _subscription?.cancel();
    await _socket?.close();
    _socket = null;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}

/// FluidNC / MKS WebSocket terminal (usually port 81 on MKS DLC32).
class WifiWebSocketTransport extends StreamingTransport {
  WifiWebSocketTransport(this.url);

  final String url;

  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();
  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;

  @override
  TransportKind get kind => TransportKind.wifiWs;

  @override
  String get label => url;

  @override
  Stream<Uint8List> get data => _controller.stream;

  @override
  Future<void> connect() async {
    final socket = await WebSocket.connect(url)
        .timeout(const Duration(seconds: 8));
    socket.pingInterval = const Duration(seconds: 20);
    _socket = socket;
    _subscription = socket.listen(
      (dynamic message) {
        if (message is String) {
          _controller.add(Uint8List.fromList(utf8.encode(message)));
        } else if (message is List<int>) {
          _controller.add(Uint8List.fromList(message));
        }
      },
      onError: (Object error, StackTrace stack) {
        _controller.addError(error, stack);
      },
      onDone: () {
        if (!_controller.isClosed) {
          _controller.close();
        }
      },
      cancelOnError: false,
    );
  }

  @override
  Future<void> write(List<int> bytes) async {
    final socket = _socket;
    if (socket == null) throw const TransportException('WebSocket is closed');
    socket.add(latin1.decode(bytes));
  }

  @override
  Future<void> onClose() async {
    await _subscription?.cancel();
    await _socket?.close();
    _socket = null;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
