import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../licensing/access_service.dart';
import '../licensing/google_play_billing_controller.dart';
import '../models/job_models.dart';
import '../models/machine_profile.dart';
import 'app_info.dart';

/// Persistent, non-personal app settings plus the offline access state.
class AppController extends ChangeNotifier {
  AppController({
    required SharedPreferences preferences,
    required AccessService accessService,
    required AccessInfo accessInfo,
    required bool freeOnLinux,
    Locale? systemLocale,
  })  : _preferences = preferences,
        _accessService = accessService,
        _accessInfo = accessInfo,
        freeOnLinux = freeOnLinux,
        _systemLocale = systemLocale {
    _localeCode = _initialLocale();
    _onboardingDone = _preferences.getBool(_onboardingKey) ?? false;
    _profile = MachineProfile.decode(
      _preferences.getString(_profileKey),
    );
    if (!freeOnLinux && accessInfo.isTrial) {
      _accessTimer = Timer.periodic(
        const Duration(seconds: 45),
        (_) => unawaited(refreshAccess()),
      );
    }
  }

  static const String _localeKey = 'locale';
  static const String _onboardingKey = 'onboarding_done';
  static const String _profileKey = 'machine_profile';

  final SharedPreferences _preferences;
  final AccessService _accessService;
  final bool freeOnLinux;
  final Locale? _systemLocale;

  late String _localeCode;
  late bool _onboardingDone;
  late MachineProfile _profile;
  AccessInfo _accessInfo;
  Timer? _accessTimer;
  GooglePlayBillingController? _billing;

  String get localeCode => _localeCode;
  Locale get locale => Locale(_localeCode);
  bool get onboardingDone => _onboardingDone;
  MachineProfile get profile => _profile;
  AccessInfo get access => _accessInfo;
  bool get hasAccess => _accessInfo.isAllowed;
  bool get isOnTrial => _accessInfo.isTrial;
  int get trialDaysRemaining => _accessInfo.remainingDays;
  bool get isLicensed => _accessInfo.isLicensed;
  GooglePlayBillingController? get billing => _billing;

  set billing(GooglePlayBillingController? value) {
    if (identical(_billing, value)) return;
    _billing?.dispose();
    _billing = value;
    notifyListeners();
  }

  String _initialLocale() {
    final saved = _preferences.getString(_localeKey);
    if (saved != null && AppInfo.supportedLanguageCodes.contains(saved)) {
      return saved;
    }
    final system =
        _systemLocale?.languageCode ?? PlatformDispatcher.instance.locale.languageCode;
    if (AppInfo.supportedLanguageCodes.contains(system)) return system;
    return 'en';
  }

  Future<void> setLocale(String code) async {
    if (!AppInfo.supportedLanguageCodes.contains(code)) return;
    if (code == _localeCode) return;
    _localeCode = code;
    await _preferences.setString(_localeKey, code);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    if (_onboardingDone) return;
    _onboardingDone = true;
    await _preferences.setBool(_onboardingKey, true);
    notifyListeners();
  }

  Future<void> updateProfile(MachineProfile profile) async {
    _profile = profile;
    await _preferences.setString(_profileKey, profile.encode());
    notifyListeners();
  }

  Future<void> refreshAccess() async {
    final next = await _accessService.refresh();
    if (_sameAccess(next, _accessInfo)) return;
    _accessInfo = next;
    if (next.isLicensed && _accessTimer != null) {
      _accessTimer?.cancel();
      _accessTimer = null;
    }
    notifyListeners();
  }

  Future<LicenseActivation> activateLicense(String key) async {
    final result = await _accessService.activate(key);
    if (result.success && result.access != null) {
      _accessInfo = result.access!;
      _accessTimer?.cancel();
      _accessTimer = null;
      notifyListeners();
    }
    return result;
  }

  Future<bool> activateGooglePlayPurchase({
    required String productId,
    required String orderId,
    required DateTime purchasedAt,
  }) async {
    final result = await _accessService.activateGooglePlayPurchase(
      productId: productId,
      orderId: orderId,
      purchasedAt: purchasedAt,
    );
    if (!result.success || result.access == null) return false;
    _accessInfo = result.access!;
    _accessTimer?.cancel();
    _accessTimer = null;
    notifyListeners();
    return true;
  }

  bool _sameAccess(AccessInfo a, AccessInfo b) =>
      a.kind == b.kind &&
      a.remainingDays == b.remainingDays &&
      a.license?.id == b.license?.id;

  @override
  void dispose() {
    _accessTimer?.cancel();
    _billing?.dispose();
    _billing = null;
    super.dispose();
  }
}
