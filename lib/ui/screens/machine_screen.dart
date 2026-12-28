import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../l10n/app_strings.dart';
import '../../models/grbl_status.dart';
import '../../services/machine_controller.dart';
import '../../services/transport/ble_transport.dart';
import '../../services/transport/machine_transport.dart';
import '../theme/carveloom_theme.dart';
import '../widgets/common.dart';

class MachineScreen extends StatefulWidget {
  const MachineScreen({super.key});

  @override
  State<MachineScreen> createState() => _MachineScreenState();
}

class _MachineScreenState extends State<MachineScreen> {
  late TransportKind _kind;
  late TextEditingController _host;
  late TextEditingController _port;
  late TextEditingController _wsUrl;
  late TextEditingController _console;
  late TextEditingController _moveX;
  late TextEditingController _moveY;
  late TextEditingController _moveZ;
  String? _serialPort;
  String? _bleId;
  double _jogStep = 1;
  double _testPower = 5;
  bool _firing = false;
  bool _didInitialise = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppController>().profile;
    _kind = TransportKind.serial;
    _host = TextEditingController(text: profile.wifiHost);
    _port = TextEditingController(text: '${profile.wifiTcpPort}');
    _wsUrl = TextEditingController(text: profile.wifiWsUrl);
    _console = TextEditingController();
    _moveX = TextEditingController(text: profile.originX.toStringAsFixed(2));
    _moveY = TextEditingController(text: profile.originY.toStringAsFixed(2));
    _moveZ = TextEditingController(text: profile.originZ.toStringAsFixed(2));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_scanSerial());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitialise) return;
    _didInitialise = true;
  }

  @override
  void dispose() {
    if (_firing) {
      final machine = context.read<MachineController>();
      unawaited(machine.laserOff().catchError((_) {}));
    }
    _host.dispose();
    _port.dispose();
    _wsUrl.dispose();
    _console.dispose();
    _moveX.dispose();
    _moveY.dispose();
    _moveZ.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.watch<AppController>();
    final machine = context.watch<MachineController>();
    final left = <Widget>[
      _connectionCard(context, app, machine),
      _profileCard(context, app, machine),
      _limitSettingsCard(context, app, machine),
    ];
    final right = <Widget>[
      const JobProgressCard(),
      _positionCard(context, machine),
      _jogCard(context, machine),
      _laserCard(context, app, machine),
      _consoleCard(context, machine),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1020;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('machineTitle'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(children: left),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(children: right),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('machineTitle'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              ...left,
              ...right,
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Connection
  // ---------------------------------------------------------------------------

  Widget _connectionCard(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final connected = machine.phase == ConnectionPhase.connected;
    return SectionCard(
      title: s.t('connection'),
      subtitle: s.t('connectionSubtitle'),
      icon: Icons.cable_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (connected) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BrandColors.good.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: BrandColors.good.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: BrandColors.good,
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      machine.deviceLabel,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: machine.disconnect,
                    child: Text(s.t('disconnect')),
                  ),
                ],
              ),
            ),
          ] else ...[
            InputDecorator(
              decoration: InputDecoration(labelText: s.t('transport')),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<TransportKind>(
                  value: _kind,
                  isExpanded: true,
                  isDense: true,
                  dropdownColor: BrandColors.cardHigh,
                  items: _availableTransports()
                      .map(
                        (kind) => DropdownMenuItem<TransportKind>(
                          value: kind,
                          child: Text(_transportLabel(context, kind)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _kind = value);
                    if (value == TransportKind.serial) {
                      unawaited(_scanSerial());
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            _connectionFields(context, app, machine),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: machine.isConnecting
                      ? null
                      : () => _connect(context, app, machine),
                  icon: machine.isConnecting
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link_rounded, size: 18),
                  label: Text(s.t('connect')),
                ),
                if (machine.isConnecting) ...[
                  const SizedBox(width: 9),
                  Text(
                    s.t('connectionConnecting'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: BrandColors.muted,
                        ),
                  ),
                ],
              ],
            ),
          ],
          if (!connected && machine.connectionError != null) ...[
            const SizedBox(height: 10),
            Text(
              '${s.t('connectionFailed')}: ${machine.connectionError}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BrandColors.danger,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _connectionFields(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final profile = app.profile;
    switch (_kind) {
      case TransportKind.serial:
        final infos = machine.serialPortInfos;
        final ports = infos.map((info) => info.portName).toList();
        final descriptions = {
          for (final info in infos) info.portName: info.description,
        };
        final selected =
            (_serialPort != null && ports.contains(_serialPort))
                ? _serialPort
                : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: s.t('serialPort')),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selected,
                        isExpanded: true,
                        isDense: true,
                        dropdownColor: BrandColors.cardHigh,
                        hint: Text(s.t('chooseDevice')),
                        items: ports
                            .map(
                              (port) => DropdownMenuItem<String>(
                                value: port,
                                child: Text(
                                  descriptions[port] == null ||
                                          descriptions[port]!.isEmpty
                                      ? port
                                      : '$port · ${descriptions[port]}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _serialPort = value),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: s.t('refresh'),
                  onPressed: machine.isScanning ? null : _scanSerial,
                  icon: machine.isScanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (ports.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  s.t('noDevicesFound'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.muted,
                      ),
                ),
              ),
            const SizedBox(height: 10),
            NumberField(
              label: s.t('baudRate'),
              value: profile.serialBaud.toDouble(),
              decimals: 0,
              min: 9600,
              max: 1000000,
              onChanged: (value) => app.updateProfile(
                profile.copyWith(serialBaud: value.round()),
              ),
            ),
            if (Platform.isAndroid) ...[
              const SizedBox(height: 6),
              Text(
                s.t('usbHint'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: BrandColors.muted,
                    ),
              ),
            ],
          ],
        );
      case TransportKind.wifiTcp:
        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _host,
                    decoration: InputDecoration(
                      labelText: s.t('wifiHost'),
                      hintText: '192.168.4.1',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _port,
                    keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('wifiPort')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.t('connectionSubtitle'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BrandColors.muted,
                    fontSize: 11,
                  ),
            ),
          ],
        );
      case TransportKind.wifiWs:
        return TextField(
          controller: _wsUrl,
          decoration: InputDecoration(
            labelText: s.t('wifiUrl'),
            hintText: s.t('wifiUrlHint'),
          ),
        );
      case TransportKind.ble:
        final devices = machine.bleDevices;
        final selected = _bleId != null && devices.any((e) => e.id == _bleId)
            ? _bleId
            : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InputDecorator(
                    decoration: InputDecoration(labelText: s.t('bleDevice')),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selected,
                        isExpanded: true,
                        isDense: true,
                        dropdownColor: BrandColors.cardHigh,
                        hint: Text(s.t('chooseDevice')),
                        items: devices
                            .map(
                              (entry) => DropdownMenuItem<String>(
                                value: entry.id,
                                child: Text(
                                  '${entry.name}  ${entry.rssi} dBm',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _bleId = value),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: s.t('scan'),
                  onPressed: machine.isScanning ? null : _scanBle,
                  icon: machine.isScanning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.bluetooth_searching_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              s.t('bleHint'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BrandColors.muted,
                  ),
            ),
          ],
        );
      case TransportKind.simulator:
        return Text(
          s.t('simulatorHint'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: BrandColors.muted,
                height: 1.4,
              ),
        );
    }
  }

  List<TransportKind> _availableTransports() {
    return const [
      TransportKind.serial,
      TransportKind.wifiTcp,
      TransportKind.wifiWs,
      TransportKind.ble,
      TransportKind.simulator,
    ];
  }

  String _transportLabel(BuildContext context, TransportKind kind) {
    final s = context.s;
    return switch (kind) {
      TransportKind.serial => s.t('transportSerial'),
      TransportKind.wifiTcp => s.t('transportWifiTcp'),
      TransportKind.wifiWs => s.t('transportWifiWs'),
      TransportKind.ble => s.t('transportBle'),
      TransportKind.simulator => s.t('transportSimulator'),
    };
  }

  Future<void> _scanSerial() async {
    final machine = context.read<MachineController>();
    await machine.scanSerialPorts();
    if (!mounted) return;
    final ports = machine.serialPorts;
    if (_serialPort == null || !ports.contains(_serialPort)) {
      setState(() => _serialPort = ports.isEmpty ? null : ports.first);
    }
  }

  Future<void> _scanBle() async {
    final machine = context.read<MachineController>();
    await machine.scanBleDevices();
    if (!mounted) return;
    if (_bleId == null && machine.bleDevices.isNotEmpty) {
      setState(() => _bleId = machine.bleDevices.first.id);
    }
  }

  Future<void> _connect(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) async {
    final s = context.s;
    if (machine.isConnecting) return;
    try {
      switch (_kind) {
        case TransportKind.serial:
          final port = _serialPort;
          if (port == null) {
            _snack(context, s.t('chooseDevice'));
            return;
          }
          await machine.connectSerial(port);
        case TransportKind.wifiTcp:
          final host = _host.text.trim();
          final port = int.tryParse(_port.text.trim());
          if (host.isEmpty || port == null || port < 1 || port > 65535) {
            _snack(context, s.t('connectionFailed'));
            return;
          }
          await app.updateProfile(
            app.profile.copyWith(wifiHost: host, wifiTcpPort: port),
          );
          await machine.connectWifiTcp(host, port);
        case TransportKind.wifiWs:
          final url = _wsUrl.text.trim();
          final uri = Uri.tryParse(url);
          if (uri == null ||
              (uri.scheme != 'ws' && uri.scheme != 'wss') ||
              uri.host.isEmpty) {
            _snack(context, s.t('connectionFailed'));
            return;
          }
          await app.updateProfile(app.profile.copyWith(wifiWsUrl: url));
          await machine.connectWifiWebSocket(url);
        case TransportKind.ble:
          BleDeviceEntry? entry;
          for (final candidate in machine.bleDevices) {
            if (candidate.id == _bleId) {
              entry = candidate;
              break;
            }
          }
          if (entry == null) {
            _snack(context, s.t('chooseDevice'));
            return;
          }
          await machine.connectBle(entry);
        case TransportKind.simulator:
          await machine.connectSimulator();
      }
      if (!context.mounted) return;
      if (machine.phase != ConnectionPhase.connected) {
        _snack(
          context,
          '${s.t('connectionFailed')}: ${machine.connectionError ?? ''}',
        );
      }
    } catch (error) {
      if (context.mounted) {
        _snack(context, '${s.t('connectionFailed')}: $error');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Profile / origin / limits
  // ---------------------------------------------------------------------------

  Widget _profileCard(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final profile = app.profile;
    return SectionCard(
      title: s.t('machineProfile'),
      subtitle: profile.name,
      icon: Icons.precision_manufacturing_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('workArea'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: BrandColors.orangeBright,
                ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: NumberField(
                  label: s.t('bedWidth'),
                  value: profile.bedWidthMm,
                  decimals: 1,
                  min: 10,
                  max: 5000,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(
                      bedWidthMm: value,
                      maxTravelX: value,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NumberField(
                  label: s.t('bedHeight'),
                  value: profile.bedHeightMm,
                  decimals: 1,
                  min: 10,
                  max: 5000,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(
                      bedHeightMm: value,
                      maxTravelY: value,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: NumberField(
                  label: s.t('zTravel'),
                  value: profile.zTravelMm,
                  decimals: 1,
                  min: 1,
                  max: 1000,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(
                      zTravelMm: value,
                      maxTravelZ: value,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NumberField(
                  label: s.t('jogFeed'),
                  value: profile.jogFeed.toDouble(),
                  decimals: 0,
                  min: 100,
                  max: 8000,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(jogFeed: value.round()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.t('workAreaHint'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: BrandColors.muted,
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            s.t('workOriginSetup'),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: BrandColors.orangeBright,
                ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: NumberField(
                  label: s.t('originX'),
                  value: profile.originX,
                  decimals: 2,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(originX: value),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NumberField(
                  label: s.t('originY'),
                  value: profile.originY,
                  decimals: 2,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(originY: value),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NumberField(
                  label: s.t('originZ'),
                  value: profile.originZ,
                  decimals: 2,
                  onChanged: (value) => app.updateProfile(
                    profile.copyWith(originZ: value),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            s.t('originHint'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: BrandColors.muted,
                  fontSize: 11,
                  height: 1.3,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: machine.isConnected
                    ? () {
                        final profileNow =
                            context.read<AppController>().profile;
                        final position = context
                            .read<MachineController>()
                            .position;
                        context.read<AppController>().updateProfile(
                              profileNow.copyWith(
                                originX: position.x,
                                originY: position.y,
                                originZ: position.z,
                              ),
                            );
                        _snack(context, s.t('saved'));
                      }
                    : null,
                icon: const Icon(Icons.my_location_rounded, size: 17),
                label: Text(s.t('setOriginFromLaser')),
              ),
              OutlinedButton.icon(
                onPressed: machine.isConnected
                    ? () => _run(
                          context,
                          () => machine.moveToOrigin(profile),
                        )
                    : null,
                icon: const Icon(Icons.home_work_outlined, size: 17),
                label: Text(s.t('goToOrigin')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _limitSettingsCard(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final profile = app.profile;
    return SectionCard(
      title: s.t('limitSwitchesTitle'),
      icon: Icons.sensors_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _profileSwitch(
            context,
            title: s.t('softLimits'),
            value: profile.softLimits,
            onChanged: (value) => app.updateProfile(
              profile.copyWith(softLimits: value),
            ),
          ),
          _profileSwitch(
            context,
            title: s.t('hardLimits'),
            value: profile.hardLimits,
            onChanged: (value) => app.updateProfile(
              profile.copyWith(hardLimits: value),
            ),
          ),
          _profileSwitch(
            context,
            title: s.t('homingEnabled'),
            value: profile.homingEnabled,
            onChanged: (value) => app.updateProfile(
              profile.copyWith(homingEnabled: value),
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilterChip(
                label: Text(s.t('invertHomingX')),
                selected: profile.invertHomingX,
                onSelected: (value) => app.updateProfile(
                  profile.copyWith(invertHomingX: value),
                ),
              ),
              FilterChip(
                label: Text(s.t('invertHomingY')),
                selected: profile.invertHomingY,
                onSelected: (value) => app.updateProfile(
                  profile.copyWith(invertHomingY: value),
                ),
              ),
              FilterChip(
                label: Text(s.t('invertHomingZ')),
                selected: profile.invertHomingZ,
                onSelected: (value) => app.updateProfile(
                  profile.copyWith(invertHomingZ: value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: machine.isConnected
                    ? () => _applyLimits(context, app, machine)
                    : null,
                icon: const Icon(Icons.upload_rounded, size: 17),
                label: Text(s.t('applyLimitSettings')),
              ),
              OutlinedButton.icon(
                onPressed: machine.isConnected
                    ? () => _run(
                          context,
                          machine.readGrblSettings,
                        )
                    : null,
                icon: const Icon(Icons.download_rounded, size: 17),
                label: Text(s.t('readSettings')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _profileSwitch(
    BuildContext context, {
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }

  Future<void> _applyLimits(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final s = context.s;
        return AlertDialog(
          title: Text(s.t('applyLimitConfirmTitle')),
          content: Text(s.t('applyLimitConfirmBody')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(s.t('apply')),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !context.mounted) return;
    await _run(
      context,
      () => machine.applyLimitSettings(app.profile),
    );
  }

  // ---------------------------------------------------------------------------
  // Position, jog, laser
  // ---------------------------------------------------------------------------

  Widget _positionCard(BuildContext context, MachineController machine) {
    final s = context.s;
    final position = machine.position;
    final connected = machine.isConnected;
    return SectionCard(
      title: s.t('livePosition'),
      icon: Icons.my_location_rounded,
      trailing: StatusPill(
        label: _stateLabel(context, machine.runState),
        color: _stateColor(machine.runState),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Dro(
                  axis: 'X',
                  value: connected ? position.x : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Dro(
                  axis: 'Y',
                  value: connected ? position.y : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Dro(
                  axis: 'Z',
                  value: connected ? position.z : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.sensors_rounded,
                  size: 15,
                  color: BrandColors.muted,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: BrandColors.muted,
                        ),
                    children: [
                      TextSpan(text: '${s.t('limitPins')}: '),
                      TextSpan(
                        text: connected
                            ? (machine.status?.pins.isNotEmpty == true
                                ? machine.status!.pins
                                : s.t('noPins'))
                            : s.t('unknown'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: BrandColors.orangeBright,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            s.t('moveToTitle'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: BrandColors.muted,
                ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: _MoveField(axis: 'X', controller: _moveX)),
              const SizedBox(width: 8),
              Expanded(child: _MoveField(axis: 'Y', controller: _moveY)),
              const SizedBox(width: 8),
              Expanded(child: _MoveField(axis: 'Z', controller: _moveZ)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.t('moveToHint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.muted,
                        fontSize: 11,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: connected ? () => _moveTo(machine) : null,
                icon: const Icon(Icons.open_with_rounded, size: 17),
                label: Text(s.t('move')),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: connected
                    ? () => _run(context, machine.home)
                    : null,
                icon: const Icon(Icons.home_outlined, size: 17),
                label: Text(s.t('home')),
              ),
              OutlinedButton.icon(
                onPressed: connected
                    ? () => _run(context, machine.unlock)
                    : null,
                icon: const Icon(Icons.lock_open_rounded, size: 17),
                label: Text(s.t('unlock')),
              ),
              OutlinedButton.icon(
                onPressed: connected
                    ? () => _run(context, machine.softReset)
                    : null,
                icon: const Icon(Icons.restart_alt_rounded, size: 17),
                label: Text(s.t('resetController')),
              ),
            ],
          ),
          if (machine.lastError != null) ...[
            const SizedBox(height: 10),
            Text(
              machine.lastError!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BrandColors.danger,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _jogCard(BuildContext context, MachineController machine) {
    final s = context.s;
    final connected = machine.isConnected;
    final enabled = connected && !machine.jobActive;
    return SectionCard(
      title: s.t('jog'),
      icon: Icons.control_camera_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('jogStep'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: BrandColors.muted,
                ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 6,
            children: [0.1, 1.0, 10.0, 50.0]
                .map(
                  (step) => ChoiceChip(
                    label: Text(
                      step == step.roundToDouble()
                          ? step.round().toString()
                          : step.toString(),
                    ),
                    selected: _jogStep == step,
                    onSelected: (_) => setState(() => _jogStep = step),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          Center(
            child: Column(
              children: [
                _JogButton(
                  label: 'Y+',
                  icon: Icons.keyboard_arrow_up_rounded,
                  enabled: enabled,
                  onTap: () => _jog(machine, 'Y', _jogStep),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _JogButton(
                      label: 'X−',
                      icon: Icons.keyboard_arrow_left_rounded,
                      enabled: enabled,
                      onTap: () => _jog(machine, 'X', -_jogStep),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: BrandColors.border),
                      ),
                      child: const Icon(
                        Icons.fiber_manual_record,
                        color: BrandColors.orange,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _JogButton(
                      label: 'X+',
                      icon: Icons.keyboard_arrow_right_rounded,
                      enabled: enabled,
                      onTap: () => _jog(machine, 'X', _jogStep),
                    ),
                  ],
                ),
                _JogButton(
                  label: 'Y−',
                  icon: Icons.keyboard_arrow_down_rounded,
                  enabled: enabled,
                  onTap: () => _jog(machine, 'Y', -_jogStep),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _JogButton(
                label: 'Z−',
                icon: Icons.keyboard_arrow_down_rounded,
                enabled: enabled,
                onTap: () => _jog(machine, 'Z', -_jogStep),
              ),
              const SizedBox(width: 8),
              _JogButton(
                label: 'Z+',
                icon: Icons.keyboard_arrow_up_rounded,
                enabled: enabled,
                onTap: () => _jog(machine, 'Z', _jogStep),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _laserCard(
    BuildContext context,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final enabled = machine.isConnected && !machine.jobActive;
    final sValue =
        (app.profile.laserMaxS * _testPower / 100).round().clamp(1, 1000000).toInt();
    return SectionCard(
      title: s.t('laserTest'),
      icon: Icons.flare_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: BrandColors.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: BrandColors.danger.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              s.t('laserTestHint'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.4,
                  ),
            ),
          ),
          LabeledSlider(
            label: s.t('laserTestPower'),
            value: _testPower,
            min: 1,
            max: 100,
            divisions: 99,
            valueText: '${_testPower.round()}%',
            onChanged: (value) => setState(() => _testPower = value),
          ),
          Text(
            'S$sValue',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: BrandColors.orangeBright,
                ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final hold = _FireButton(
                enabled: enabled,
                firing: _firing,
                label: s.t('holdToFire'),
                onChanged: (firing) => _setFiring(
                  machine,
                  firing,
                  sValue,
                ),
              );
              final off = OutlinedButton.icon(
                onPressed: enabled
                    ? () => _run(context, machine.laserOff)
                    : null,
                icon: const Icon(Icons.timer_off_outlined, size: 17),
                label: Text(s.t('laserOff')),
              );
              if (constraints.maxWidth < 500) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    hold,
                    const SizedBox(height: 8),
                    off,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: hold),
                  const SizedBox(width: 10),
                  off,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _setFiring(
    MachineController machine,
    bool firing,
    int sValue,
  ) async {
    setState(() => _firing = firing);
    try {
      if (firing) {
        await machine.laserOn(sValue);
      } else {
        await machine.laserOff();
      }
    } catch (_) {
      if (mounted) setState(() => _firing = false);
    }
  }

  Widget _consoleCard(BuildContext context, MachineController machine) {
    final s = context.s;
    final connected = machine.isConnected;
    final lines = machine.console.length > 40
        ? machine.console.sublist(machine.console.length - 40)
        : machine.console;
    return SectionCard(
      title: s.t('advancedConsole'),
      icon: Icons.terminal_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${s.t('firmwareLabel')}: ',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: BrandColors.muted,
                    ),
              ),
              Expanded(
                child: Text(
                  machine.firmware ?? s.t('unknown'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.orangeBright,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 150,
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF070C11),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: BrandColors.border),
            ),
            child: lines.isEmpty
                ? Text(
                    s.t('consoleEmpty'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: BrandColors.muted,
                        ),
                  )
                : SingleChildScrollView(
                    reverse: true,
                    child: SizedBox(
                      width: double.infinity,
                      child: SelectableText(
                        lines.join('\n'),
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 11,
                          height: 1.35,
                          color: Color(0xFFB6C8D7),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _console,
                  enabled: connected && !machine.jobActive,
                  onSubmitted: (_) => _sendConsole(machine),
                  decoration: InputDecoration(
                    hintText: s.t('consoleHint'),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: s.t('send'),
                onPressed: connected && !machine.jobActive
                    ? () => _sendConsole(machine)
                    : null,
                icon: const Icon(Icons.send_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _sendConsole(MachineController machine) async {
    final command = _console.text.trim();
    if (command.isEmpty) return;
    _console.clear();
    try {
      await machine.runConsoleCommand(command);
    } catch (error) {
      if (mounted) {
        _snack(context, context.s.t('error'));
      }
    }
  }

  Future<void> _moveTo(MachineController machine) async {
    final s = context.s;
    final x = double.tryParse(_moveX.text.replaceAll(',', '.'));
    final y = double.tryParse(_moveY.text.replaceAll(',', '.'));
    final z = double.tryParse(_moveZ.text.replaceAll(',', '.'));
    if (x == null || y == null || z == null) {
      _snack(context, s.t('error'));
      return;
    }
    await _run(
      context,
      () => machine.moveTo(MachinePosition(x, y, z)),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Future<void> _jog(MachineController machine, String axis, double delta) async {
    await _run(context, () => machine.jog(axis, delta));
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    try {
      await action();
    } catch (error) {
      if (context.mounted) {
        _snack(context, '${context.s.t('error')}: $error');
      }
    }
  }

  void _snack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _stateLabel(BuildContext context, MachineRunState state) {
    final s = context.s;
    return switch (state) {
      MachineRunState.idle => s.t('statusIdle'),
      MachineRunState.run => s.t('statusRun'),
      MachineRunState.hold => s.t('statusHold'),
      MachineRunState.jog => s.t('statusJog'),
      MachineRunState.alarm => s.t('statusAlarm'),
      MachineRunState.door => s.t('statusDoor'),
      MachineRunState.check => s.t('statusCheck'),
      MachineRunState.home => s.t('statusHome'),
      MachineRunState.sleep => s.t('statusSleep'),
      MachineRunState.config => s.t('statusConfig'),
      MachineRunState.tool => s.t('statusTool'),
      MachineRunState.unknown => s.t('statusUnknown'),
    };
  }

  Color _stateColor(MachineRunState state) {
    return switch (state) {
      MachineRunState.alarm => BrandColors.danger,
      MachineRunState.run || MachineRunState.jog => BrandColors.cyan,
      MachineRunState.idle => BrandColors.good,
      _ => BrandColors.muted,
    };
  }
}

class _Dro extends StatelessWidget {
  const _Dro({required this.axis, required this.value});

  final String axis;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1017),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: BrandColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                axis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: BrandColors.cyan,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              Text(
                'mm',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 9,
                      color: BrandColors.muted,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value?.toStringAsFixed(2) ?? '--',
              style: const TextStyle(
                fontFamily: 'NotoSans',
                fontFamilyFallback: ['NotoSansSC', 'NotoSansDevanagari'],
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: BrandColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoveField extends StatelessWidget {
  const _MoveField({required this.axis, required this.controller});

  final String axis;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      decoration: InputDecoration(
        labelText: axis,
        suffixText: 'mm',
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 10,
        ),
      ),
    );
  }
}

class _JogButton extends StatelessWidget {
  const _JogButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 54,
      child: OutlinedButton(
        onPressed: enabled ? onTap : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18),
            Text(
              label,
              style: const TextStyle(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _FireButton extends StatelessWidget {
  const _FireButton({
    required this.enabled,
    required this.firing,
    required this.label,
    required this.onChanged,
  });

  final bool enabled;
  final bool firing;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: enabled ? (_) => onChanged(true) : null,
      onPointerUp: enabled ? (_) => onChanged(false) : null,
      onPointerCancel: enabled ? (_) => onChanged(false) : null,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled
              ? (firing
                  ? BrandColors.danger
                  : BrandColors.danger.withValues(alpha: 0.12))
              : BrandColors.border.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled
                ? BrandColors.danger.withValues(alpha: 0.55)
                : BrandColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.touch_app_rounded,
              size: 18,
              color: firing ? Colors.black : BrandColors.danger,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: firing ? Colors.black : BrandColors.danger,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
