import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

import '../../models/grbl_status.dart';
import 'machine_transport.dart';

class BleDeviceEntry {
  const BleDeviceEntry({
    required this.name,
    required this.id,
    required this.rssi,
  });

  final String name;
  final String id;
  final int rssi;
}

/// Bluetooth LE UART transport.
///
/// Supports the Nordic UART Service and common HM-10/CC2541 UART modules, with
/// a generic fallback for any service exposing write + notify characteristics.
class BleTransport extends StreamingTransport {
  BleTransport(this.entry);

  final BleDeviceEntry entry;

  final StreamController<Uint8List> _controller =
      StreamController<Uint8List>.broadcast();
  StreamSubscription<Uint8List>? _valueSubscription;
  StreamSubscription<bool>? _connectionSubscription;
  String? _writeCharacteristic;
  String? _notifyCharacteristic;
  String? _notifyService;
  String? _writeService;
  bool _writeWithoutResponse = true;

  @override
  TransportKind get kind => TransportKind.ble;

  @override
  String get label => '${entry.name} (${entry.id})';

  @override
  Stream<Uint8List> get data => _controller.stream;

  @override
  Future<void> connect() async {
    await UniversalBle.connect(
      entry.id,
      timeout: const Duration(seconds: 20),
    );
    final services = await UniversalBle.discoverServices(entry.id);

    BleCharacteristic? write;
    BleCharacteristic? notify;
    String? notifyService;
    String? writeService;
    var writeWithoutResponse = false;

    const knownPairs = [
      (
        service: '6e400001-b5a3-f393-e0a9-e50e24dcca9e',
        write: '6e400002-b5a3-f393-e0a9-e50e24dcca9e',
        notify: '6e400003-b5a3-f393-e0a9-e50e24dcca9e',
      ),
      (
        service: '0000ffe0-0000-1000-8000-00805f9b34fb',
        write: '0000ffe1-0000-1000-8000-00805f9b34fb',
        notify: '0000ffe1-0000-1000-8000-00805f9b34fb',
      ),
      (
        service: '0000ff00-0000-1000-8000-00805f9b34fb',
        write: '0000ff02-0000-1000-8000-00805f9b34fb',
        notify: '0000ff01-0000-1000-8000-00805f9b34fb',
      ),
    ];
    for (final pair in knownPairs) {
      for (final service in services) {
        if (_normalizeUuid(service.uuid) != pair.service) continue;
        for (final characteristic in service.characteristics) {
          final uuid = _normalizeUuid(characteristic.uuid);
          if (uuid == pair.write &&
              (characteristic.properties.contains(CharacteristicProperty.write) ||
                  characteristic.properties
                      .contains(CharacteristicProperty.writeWithoutResponse))) {
            write = characteristic;
            writeService = service.uuid;
            writeWithoutResponse = characteristic.properties
                .contains(CharacteristicProperty.writeWithoutResponse);
          }
          if (uuid == pair.notify &&
              (characteristic.properties
                      .contains(CharacteristicProperty.notify) ||
                  characteristic.properties
                      .contains(CharacteristicProperty.indicate))) {
            notify = characteristic;
            notifyService = service.uuid;
          }
        }
      }
    }

    if (write == null || notify == null) {
      for (final service in services) {
        for (final characteristic in service.characteristics) {
          final p = characteristic.properties;
          if (write == null &&
              (p.contains(CharacteristicProperty.write) ||
                  p.contains(CharacteristicProperty.writeWithoutResponse))) {
            write = characteristic;
            writeService = service.uuid;
            writeWithoutResponse = p
                .contains(CharacteristicProperty.writeWithoutResponse);
          }
          if (notify == null &&
              (p.contains(CharacteristicProperty.notify) ||
                  p.contains(CharacteristicProperty.indicate))) {
            notify = characteristic;
            notifyService = service.uuid;
          }
        }
      }
    }
    if (write == null || notify == null || notifyService == null || writeService == null) {
      await UniversalBle.disconnect(entry.id);
      throw const TransportException(
        'No writable + notify BLE UART characteristic found',
      );
    }
    _writeCharacteristic = write.uuid;
    _notifyCharacteristic = notify.uuid;
    _notifyService = notifyService;
    _writeService = writeService;
    _writeWithoutResponse = writeWithoutResponse;

    if (notify.properties.contains(CharacteristicProperty.notify)) {
      await UniversalBle.subscribeNotifications(
        entry.id,
        notifyService,
        notify.uuid,
      );
    } else {
      await UniversalBle.subscribeIndications(
        entry.id,
        notifyService,
        notify.uuid,
      );
    }
    _valueSubscription = UniversalBle.characteristicValueStream(
      entry.id,
      notify.uuid,
      serviceId: notifyService,
    ).listen(
      _controller.add,
      onError: (Object error, StackTrace stack) {
        _controller.addError(error, stack);
      },
    );
    _connectionSubscription = UniversalBle.connectionStream(entry.id).listen(
      (connected) {
        if (!connected && !_controller.isClosed) {
          _controller.close();
        }
      },
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  @override
  Future<void> write(List<int> bytes) async {
    final characteristic = _writeCharacteristic;
    final service = _writeService;
    if (characteristic == null || service == null) {
      throw const TransportException('BLE UART is not connected');
    }
    await UniversalBle.write(
      entry.id,
      service,
      characteristic,
      Uint8List.fromList(bytes),
      withoutResponse: _writeWithoutResponse,
      timeout: const Duration(seconds: 10),
    );
  }

  @override
  Future<void> onClose() async {
    await _valueSubscription?.cancel();
    await _connectionSubscription?.cancel();
    final service = _notifyService;
    final notify = _notifyCharacteristic;
    if (service != null && notify != null) {
      try {
        await UniversalBle.unsubscribe(entry.id, service, notify);
      } catch (_) {
        // Ignore.
      }
    }
    _writeCharacteristic = null;
    _notifyCharacteristic = null;
    _notifyService = null;
    _writeService = null;
    try {
      await UniversalBle.disconnect(entry.id);
    } catch (_) {
      // Ignore.
    }
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  static String _normalizeUuid(String value) {
    var v = value.toLowerCase();
    if (v.length == 4) {
      v = '0000$v-0000-1000-8000-00805f9b34fb';
    } else if (v.length == 8) {
      v = '$v-0000-1000-8000-00805f9b34fb';
    }
    return v;
  }
}
