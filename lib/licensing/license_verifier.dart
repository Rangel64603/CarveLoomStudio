import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../core/app_info.dart';
import '../models/job_models.dart';

enum LicenseError {
  invalidFormat,
  invalidSignature,
  wrongProduct,
  wrongVersion,
  expired,
  unsupportedPlan,
}

class LicenseVerification {
  const LicenseVerification.valid(this.payload)
      : valid = true,
        error = null;

  const LicenseVerification.invalid(this.error)
      : valid = false,
        payload = null;

  final bool valid;
  final LicensePayload? payload;
  final LicenseError? error;
}

/// Verifies `CLS1.<base64url(payload)>.<base64url(signature)>` offline using
/// Ed25519. No network call is made.
class LicenseVerifier {
  LicenseVerifier({String publicKeyBase64 = AppInfo.licencePublicKey})
      : _publicKey = _decodeBase64(publicKeyBase64);

  static const String prefix = 'CLS1';

  final Uint8List _publicKey;

  Future<LicenseVerification> verify(String key) async {
    final parts = key.trim().split('.');
    if (parts.length != 3 || parts[0] != prefix) {
      return const LicenseVerification.invalid(LicenseError.invalidFormat);
    }
    try {
      final payloadBytes = _decodeBase64(parts[1]);
      final signatureBytes = _decodeBase64(parts[2]);
      final algorithm = Ed25519();
      final publicKey = SimplePublicKey(
        _publicKey,
        type: KeyPairType.ed25519,
      );
      final signature = Signature(
        signatureBytes,
        publicKey: publicKey,
      );
      final ok = await algorithm.verify(payloadBytes, signature: signature);
      if (!ok) {
        return const LicenseVerification.invalid(LicenseError.invalidSignature);
      }
      final decoded = jsonDecode(utf8.decode(payloadBytes));
      if (decoded is! Map<String, dynamic>) {
        return const LicenseVerification.invalid(LicenseError.invalidFormat);
      }
      if (decoded['product'] != AppInfo.name) {
        return const LicenseVerification.invalid(LicenseError.wrongProduct);
      }
      if (decoded['v'] != 1) {
        return const LicenseVerification.invalid(LicenseError.wrongVersion);
      }
      final plan = decoded['plan'];
      if (plan is! String || plan.isEmpty) {
        return const LicenseVerification.invalid(LicenseError.unsupportedPlan);
      }
      final expiresRaw = decoded['expires'];
      if (expiresRaw is String) {
        final expires = DateTime.tryParse(expiresRaw);
        if (expires == null || DateTime.now().toUtc().isAfter(expires.toUtc())) {
          return const LicenseVerification.invalid(LicenseError.expired);
        }
      }
      final issuedRaw = decoded['issued'];
      final issued = issuedRaw is String
          ? (DateTime.tryParse(issuedRaw) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc();
      final payload = LicensePayload(
        id: (decoded['id'] as String?) ?? '',
        plan: plan,
        issued: issued,
        licensee: (decoded['licensee'] as String?) ?? '',
      );
      return LicenseVerification.valid(payload);
    } catch (_) {
      return const LicenseVerification.invalid(LicenseError.invalidFormat);
    }
  }

  static Uint8List _decodeBase64(String value) {
    final padded = value.padRight((value.length + 3) ~/ 4 * 4, '=');
    return base64Url.decode(padded);
  }
}
