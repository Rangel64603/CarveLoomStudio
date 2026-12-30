/// Product-wide constants for CarveLoom Studio.
///
/// Keep the English product name in every user-visible surface, manifest,
/// declaration and screenshot.
class AppInfo {
  const AppInfo._();

  static const String name = 'CarveLoom Studio';
  static const String version = '1.0.0';
  static const String buildNumber = '1';
  static const String description =
      'Cross-platform GRBL laser engraving control, image and 3D relief studio.';
  static const String copyright = 'Copyright © 2026 CarveLoom Studio';

  static const String packageName = 'com.carveloom.carveloom_studio';
  static const String appId = 'studio.carveloom.app';

  static const String projectUrl =
      'https://github.com/Rangel64603/carveloom-studio';
  static const String releasesUrl = '$projectUrl/releases';
  static const String privacyPolicyUrl = '$projectUrl/blob/main/docs/legal/privacy-policy.md';
  static const String safetyUrl = '$projectUrl/blob/main/docs/SAFETY.md';
  static const String supportEmail = 'Rangel.Strashimirov@gmail.com';

  /// Override at build time:
  /// `--dart-define=CARVELOOM_PURCHASE_URL=https://your-checkout.example/...`
  ///
  /// Used by the Windows/macOS purchase button. Android uses Google Play
  /// Billing instead. The default opens the buyer's mail client and does not
  /// transmit data on its own.
  static const String purchaseUrl = String.fromEnvironment(
    'CARVELOOM_PURCHASE_URL',
    defaultValue:
        'mailto:Rangel.Strashimirov@gmail.com?subject=CarveLoom%20Studio%20license',
  );

  static const Duration trialDuration = Duration(days: 30);

  /// Ed25519 public key (raw, 32 bytes, base64url) for offline licences.
  static const String licencePublicKey = 'KVB4hzJRPZgtebaYpbFsrKnDrRko2U3qVIzG4fY5jNg';

  /// One-time managed product in Google Play Console. It is intentionally
  /// overridable at build time so the Play product ID can be changed without
  /// rebuilding the licensing code.
  static const String playLicenseProductId = String.fromEnvironment(
    'CARVELOOM_PLAY_PRODUCT_ID',
    defaultValue: 'carveloom_studio_license',
  );

  static const List<String> supportedLanguageCodes = [
    'en',
    'bg',
    'ru',
    'zh',
    'hi',
    'es',
    'fr',
  ];
}
