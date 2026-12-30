import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:carveloom_studio/core/app_info.dart';
import 'package:carveloom_studio/licensing/access_service.dart';
import 'package:carveloom_studio/licensing/license_verifier.dart';
import 'package:carveloom_studio/models/job_models.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

Future<(SimpleKeyPair, SimplePublicKey)> _keyPair() async {
  final algorithm = Ed25519();
  final keyPair = await algorithm.newKeyPair();
  final publicKey = await keyPair.extractPublicKey();
  return (keyPair, publicKey);
}

String _b64(Uint8List bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

Future<String> _licence(SimpleKeyPair pair) async {
  final payload = utf8.encode(jsonEncode({
    'v': 1,
    'product': AppInfo.name,
    'plan': 'lifetime',
    'id': 'test-0001',
    'issued': DateTime.now().toUtc().toIso8601String(),
  }));
  final signature = await Ed25519().sign(payload, keyPair: pair);
  return '${LicenseVerifier.prefix}.${_b64(Uint8List.fromList(payload))}.${_b64(Uint8List.fromList(signature.bytes))}';
}

void main() {
  test('free-on-Linux never starts a trial', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_free_');
    addTearDown(() => dir.delete(recursive: true));
    final service = AccessService(
      freeOnLinux: true,
      supportDirectory: dir,
      clock: () => DateTime.utc(2026, 1, 1),
    );
    final info = await service.initialize();
    expect(info.kind, AccessKind.free);
    expect(info.isAllowed, isTrue);
    expect(File('${dir.path}/${AccessService.trialFileName}').existsSync(), isFalse);
  });

  test('paid platforms start a 30-day trial and then expire', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_trial_');
    addTearDown(() => dir.delete(recursive: true));
    var now = DateTime.utc(2026, 1, 1);
    final service = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      clock: () => now,
    );
    var info = await service.initialize();
    expect(info.kind, AccessKind.trial);
    expect(info.remainingDays, 30);
    expect(info.isAllowed, isTrue);

    now = now.add(const Duration(days: 29));
    info = await service.refresh();
    expect(info.kind, AccessKind.trial);
    expect(info.remainingDays, 1);

    now = now.add(const Duration(days: 1, seconds: 1));
    info = await service.refresh();
    expect(info.kind, AccessKind.expired);
    expect(info.isAllowed, isFalse);
  });

  test('clock rollback does not extend the trial', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_clock_');
    addTearDown(() => dir.delete(recursive: true));
    var now = DateTime.utc(2026, 1, 1);
    final service = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      clock: () => now,
    );
    await service.initialize();
    now = now.add(const Duration(days: 20));
    var info = await service.refresh();
    expect(info.remainingDays, 10);
    now = now.subtract(const Duration(days: 15));
    info = await service.refresh();
    // The last effective date (day 20) is kept.
    expect(info.remainingDays, 10);
  });

  test('a valid offline licence unlocks an expired installation', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_lic_');
    addTearDown(() => dir.delete(recursive: true));
    final (pair, publicKey) = await _keyPair();
    final verifier = LicenseVerifier(
      publicKeyBase64: _b64(Uint8List.fromList(publicKey.bytes)),
    );
    var now = DateTime.utc(2026, 1, 1);
    final service = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      verifier: verifier,
      clock: () => now,
    );
    await service.initialize();
    now = now.add(const Duration(days: 31));
    var info = await service.refresh();
    expect(info.kind, AccessKind.expired);

    final key = await _licence(pair);
    final activation = await service.activate(key);
    expect(activation.success, isTrue);
    expect(service.info.kind, AccessKind.licensed);
    expect(service.info.license!.id, 'test-0001');

    // A new process keeps the licence and does not reopen the trial.
    final restarted = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      verifier: verifier,
      clock: () => now.add(const Duration(days: 100)),
    );
    info = await restarted.initialize();
    expect(info.kind, AccessKind.licensed);
  });

  test('a malformed licence is rejected', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_bad_');
    addTearDown(() => dir.delete(recursive: true));
    final service = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      clock: () => DateTime.utc(2026, 1, 1),
    );
    await service.initialize();
    final activation = await service.activate('not-a-licence');
    expect(activation.success, isFalse);
    expect(activation.error, LicenseError.invalidFormat);
  });

  test('a Google Play purchase unlocks and survives a restart', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_play_');
    addTearDown(() => dir.delete(recursive: true));
    var now = DateTime.utc(2026, 1, 1);
    final service = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      clock: () => now,
    );
    await service.initialize();
    now = now.add(const Duration(days: 31));
    expect((await service.refresh()).kind, AccessKind.expired);

    final activation = await service.activateGooglePlayPurchase(
      productId: AppInfo.playLicenseProductId,
      orderId: 'GPA.1234-5678-9012-34567',
      purchasedAt: now,
    );
    expect(activation.success, isTrue);
    expect(service.info.kind, AccessKind.licensed);
    expect(service.info.license!.id, 'GPA.1234-5678-9012-34567');
    expect(service.info.license!.plan, 'lifetime');
    expect(service.info.license!.licensee, 'Google Play');

    final restarted = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      clock: () => now.add(const Duration(days: 100)),
    );
    final info = await restarted.initialize();
    expect(info.kind, AccessKind.licensed);
    expect(info.license!.plan, 'lifetime');
  });

  test('a Google Play receipt for another product is rejected', () async {
    final dir = await Directory.systemTemp.createTemp('carveloom_play_bad_');
    addTearDown(() => dir.delete(recursive: true));
    final service = AccessService(
      freeOnLinux: false,
      supportDirectory: dir,
      clock: () => DateTime.utc(2026, 1, 1),
    );
    await service.initialize();
    final result = await service.activateGooglePlayPurchase(
      productId: 'other.product',
      orderId: 'GPA.0000',
      purchasedAt: DateTime.utc(2026, 1, 1),
    );
    expect(result.success, isFalse);
    expect(result.error, LicenseError.wrongProduct);
    expect(service.info.kind, AccessKind.trial);
  });
}
