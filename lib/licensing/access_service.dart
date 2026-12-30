import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../core/app_info.dart';
import '../models/job_models.dart';
import 'license_verifier.dart';

class LicenseActivation {
  const LicenseActivation.success(this.access)
      : success = true,
        error = null;

  const LicenseActivation.failure(this.error)
      : success = false,
        access = null;

  final bool success;
  final AccessInfo? access;
  final LicenseError? error;
}

/// Offline trial and licence store.
///
/// Privacy: the files below stay in the app's private support directory. The
/// service itself never opens a network connection and does not use any device
/// or account identifier. Google Play purchases are handled by the separate
/// billing controller on Android; only the resulting local entitlement is stored
/// here.
class AccessService {
  AccessService({
    required this.freeOnLinux,
    required this.supportDirectory,
    LicenseVerifier? verifier,
    DateTime Function()? clock,
  })  : verifier = verifier ?? LicenseVerifier(),
        _clock = clock ?? DateTime.now;

  static const String trialFileName = 'trial_v1.json';
  static const String licenseFileName = 'license_cls1.txt';
  static const String playPurchaseFileName = 'play_purchase_v1.json';
  static const String productKey = 'carveloom.studio';

  final bool freeOnLinux;
  final Directory supportDirectory;
  final LicenseVerifier verifier;
  final DateTime Function() _clock;

  AccessInfo _info = const AccessInfo(kind: AccessKind.trial);

  AccessInfo get info => _info;

  DateTime get _now => _clock().toUtc();

  Future<AccessInfo> initialize() async {
    if (freeOnLinux) {
      _info = const AccessInfo(kind: AccessKind.free);
      return _info;
    }
    try {
      await supportDirectory.create(recursive: true);
      final now = _now;

      // Start recording the trial even when a licence is already present. If a
      // licence later disappears, it must not be possible to start a fresh
      // trial on the same installation.
      var trial = await _loadOrCreateTrial(now);
      final effectiveNow = now.isBefore(trial.lastSeen)
          ? trial.lastSeen
          : now;
      if (effectiveNow.isAfter(trial.lastSeen)) {
        trial = _TrialState(
          startedAt: trial.startedAt,
          lastSeen: effectiveNow,
        );
        await _writeTrial(trial);
      }

      final license = await _loadLicense() ?? await _loadPlayPurchase();
      if (license != null) {
        _info = AccessInfo(kind: AccessKind.licensed, license: license);
        return _info;
      }
      _info = _computeTrial(trial, effectiveNow);
      return _info;
    } catch (_) {
      // A broken filesystem must not silently unlock paid platforms. The app
      // keeps the last known access state; a fresh process starts in trial.
      _info = const AccessInfo(
        kind: AccessKind.trial,
        remainingDays: 30,
      );
      return _info;
    }
  }

  Future<AccessInfo> refresh() async {
    if (freeOnLinux) {
      _info = const AccessInfo(kind: AccessKind.free);
      return _info;
    }
    final now = _now;
    try {
      await supportDirectory.create(recursive: true);
      var trial = await _loadOrCreateTrial(now);
      final effectiveNow = now.isBefore(trial.lastSeen)
          ? trial.lastSeen
          : now;
      if (effectiveNow.isAfter(trial.lastSeen)) {
        trial = _TrialState(
          startedAt: trial.startedAt,
          lastSeen: effectiveNow,
        );
        await _writeTrial(trial);
      }
      if (_info.isLicensed || _info.kind == AccessKind.free) {
        if (_info.isLicensed) return _info;
      }
      final license = await _loadLicense() ?? await _loadPlayPurchase();
      if (license != null) {
        _info = AccessInfo(kind: AccessKind.licensed, license: license);
        return _info;
      }
      _info = _computeTrial(trial, effectiveNow);
      return _info;
    } catch (_) {
      return _info;
    }
  }

  Future<LicenseActivation> activate(String rawKey) async {
    final result = await verifier.verify(rawKey);
    if (!result.valid) {
      return LicenseActivation.failure(result.error!);
    }
    try {
      await supportDirectory.create(recursive: true);
      final file = File('${supportDirectory.path}/$licenseFileName');
      await file.writeAsString(rawKey.trim(), flush: true);
      _info = AccessInfo(kind: AccessKind.licensed, license: result.payload);
      return LicenseActivation.success(_info);
    } catch (_) {
      return const LicenseActivation.failure(LicenseError.invalidFormat);
    }
  }

  /// Stores the entitlement for a completed Google Play one-time purchase.
  ///
  /// Google Play itself remains the authority for the purchase. This local
  /// record lets the licensed app work offline after Google Play has confirmed
  /// the purchase, and lets the normal licence UI show a lifetime licence.
  Future<LicenseActivation> activateGooglePlayPurchase({
    required String productId,
    required String orderId,
    required DateTime purchasedAt,
  }) async {
    if (productId != AppInfo.playLicenseProductId) {
      return const LicenseActivation.failure(LicenseError.wrongProduct);
    }
    final trimmedOrderId = orderId.trim();
    if (trimmedOrderId.isEmpty) {
      return const LicenseActivation.failure(LicenseError.invalidFormat);
    }
    try {
      await supportDirectory.create(recursive: true);
      final file = File('${supportDirectory.path}/$playPurchaseFileName');
      final temp = File('${file.path}.tmp');
      final purchasedUtc = purchasedAt.toUtc();
      await temp.writeAsString(
        jsonEncode({
          'product': AppInfo.name,
          'productId': productId,
          'orderId': trimmedOrderId,
          'purchasedAt': purchasedUtc.toIso8601String(),
        }),
        flush: true,
      );
      await temp.rename(file.path);
      _info = AccessInfo(
        kind: AccessKind.licensed,
        license: LicensePayload(
          id: trimmedOrderId,
          plan: 'lifetime',
          issued: purchasedUtc,
          licensee: 'Google Play',
        ),
      );
      return LicenseActivation.success(_info);
    } catch (_) {
      return const LicenseActivation.failure(LicenseError.invalidFormat);
    }
  }

  Future<_TrialState> _loadOrCreateTrial(DateTime now) async {
    final file = File('${supportDirectory.path}/$trialFileName');
    if (await file.exists()) {
      try {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) {
          final start = DateTime.tryParse(decoded['startedAt'] as String? ?? '');
          final seen = DateTime.tryParse(decoded['lastSeen'] as String? ?? '');
          if (start != null && seen != null) {
            return _TrialState(startedAt: start.toUtc(), lastSeen: seen.toUtc());
          }
        }
      } catch (_) {
        // Fall through and recreate.
      }
    }
    final state = _TrialState(startedAt: now, lastSeen: now);
    await _writeTrial(state);
    return state;
  }

  Future<void> _writeTrial(_TrialState state) async {
    final file = File('${supportDirectory.path}/$trialFileName');
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(
      jsonEncode({
        'product': productKey,
        'startedAt': state.startedAt.toIso8601String(),
        'lastSeen': state.lastSeen.toIso8601String(),
      }),
      flush: true,
    );
    await temp.rename(file.path);
  }

  Future<LicensePayload?> _loadLicense() async {
    final file = File('${supportDirectory.path}/$licenseFileName');
    if (!await file.exists()) return null;
    final key = await file.readAsString();
    final result = await verifier.verify(key);
    return result.valid ? result.payload : null;
  }

  Future<LicensePayload?> _loadPlayPurchase() async {
    final file = File('${supportDirectory.path}/$playPurchaseFileName');
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['product'] != AppInfo.name) return null;
      if (decoded['productId'] != AppInfo.playLicenseProductId) return null;
      final orderId = (decoded['orderId'] as String? ?? '').trim();
      if (orderId.isEmpty) return null;
      final purchasedAt = DateTime.tryParse(
        decoded['purchasedAt'] as String? ?? '',
      );
      if (purchasedAt == null) return null;
      return LicensePayload(
        id: orderId,
        plan: 'lifetime',
        issued: purchasedAt.toUtc(),
        licensee: 'Google Play',
      );
    } catch (_) {
      return null;
    }
  }

  AccessInfo _computeTrial(_TrialState trial, DateTime effectiveNow) {
    final elapsed = effectiveNow.difference(trial.startedAt);
    if (elapsed >= AppInfo.trialDuration) {
      return AccessInfo(
        kind: AccessKind.expired,
        trialStarted: trial.startedAt,
        trialEnds: trial.startedAt.add(AppInfo.trialDuration),
      );
    }
    final remainingSeconds =
        AppInfo.trialDuration.inSeconds - elapsed.inSeconds;
    final days = math.max(0, (remainingSeconds / Duration.secondsPerDay).ceil());
    return AccessInfo(
      kind: AccessKind.trial,
      remainingDays: math.min(30, days),
      trialStarted: trial.startedAt,
      trialEnds: trial.startedAt.add(AppInfo.trialDuration),
    );
  }
}

class _TrialState {
  const _TrialState({required this.startedAt, required this.lastSeen});

  final DateTime startedAt;
  final DateTime lastSeen;
}
