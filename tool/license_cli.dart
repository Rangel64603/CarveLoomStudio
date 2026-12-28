import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'package:carveloom_studio/core/app_info.dart';
import 'package:carveloom_studio/licensing/license_verifier.dart';

/// Offline licence authority CLI.
///
/// Usage:
///   `dart run tool/license_cli.dart issue --seed <private_seed.txt> [--licensee Name] [--expires 2027-12-31]`
///   `dart run tool/license_cli.dart verify --key <key>`
///
/// The seed file must stay outside the repository. The app only embeds the
/// matching public key.
Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    _printHelp();
    exit(64);
  }
  switch (args.first) {
    case 'issue':
      await _issue(args.skip(1).toList());
    case 'verify':
      await _verify(args.skip(1).toList());
    default:
      _printHelp();
      exit(64);
  }
}

void _printHelp() {
  stdout.writeln('CarveLoom Studio licence authority');
  stdout.writeln('  issue  --seed <file> [--licensee <name>] [--expires <ISO-8601 date>]');
  stdout.writeln('  verify --key <CLS1...>');
  stdout.writeln('The default public key is ${AppInfo.licencePublicKey}');
}

String _arg(List<String> args, String flag) {
  final i = args.indexOf(flag);
  if (i < 0 || i + 1 >= args.length) return '';
  return args[i + 1];
}

Future<void> _issue(List<String> args) async {
  final seedPath = _arg(args, '--seed');
  if (seedPath.isEmpty) {
    stderr.writeln('Missing --seed.');
    exit(64);
  }
  final seedEncoded = File(seedPath).readAsStringSync().trim();
  final seed = base64Url.decode(seedEncoded.padRight((seedEncoded.length + 3) ~/ 4 * 4, '='));
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPairFromSeed(seed);
  final publicKey = await keyPair.extractPublicKey();
  final publicEncoded =
      base64Url.encode(publicKey.bytes).replaceAll('=', '');
  if (publicEncoded != AppInfo.licencePublicKey) {
    stderr.writeln('The seed does not match the public key embedded in the app. Build the app with this public key first.');
    exit(1);
  }
  final random = Random.secure();
  final idBytes = List<int>.generate(8, (_) => random.nextInt(256));
  final id = idBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  final payload = <String, dynamic>{
    'v': 1,
    'product': AppInfo.name,
    'plan': 'lifetime',
    'id': id,
    'issued': DateTime.now().toUtc().toIso8601String(),
    if (_arg(args, '--licensee').isNotEmpty) 'licensee': _arg(args, '--licensee'),
    if (_arg(args, '--expires').isNotEmpty) 'expires': _arg(args, '--expires'),
  };
  final payloadBytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  final signature = await algorithm.sign(payloadBytes, keyPair: keyPair);
  final encodedPayload =
      base64Url.encode(payloadBytes).replaceAll('=', '');
  final encodedSignature =
      base64Url.encode(signature.bytes).replaceAll('=', '');
  final key = '${LicenseVerifier.prefix}.$encodedPayload.$encodedSignature';
  stdout.writeln(key);
  stdout.writeln('licence id: $id');
  stdout.writeln('licensee: ${_arg(args, '--licensee')}');
  stdout.writeln('plan: lifetime');
}

Future<void> _verify(List<String> args) async {
  var key = _arg(args, '--key');
  if (key.isEmpty) {
    key = stdin.readLineSync() ?? '';
  }
  final result = await LicenseVerifier().verify(key);
  if (!result.valid) {
    stderr.writeln('INVALID: ${result.error?.name}');
    exit(1);
  }
  stdout.writeln('VALID: ${result.payload!.id} / ${result.payload!.plan}');
}
