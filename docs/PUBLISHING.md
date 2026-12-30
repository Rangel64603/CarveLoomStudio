# Publishing CarveLoom Studio

This guide covers the GitHub repository, signed builds, the offline licence
authority, local packaging and store/store-policy notes.

## 1. Repository

Target repository: <https://github.com/Rangel64603/carveloom-studio>

```bash
git init -b main
git add .
git commit -m "CarveLoom Studio 1.0.0"
git remote add origin https://github.com/Rangel64603/carveloom-studio.git
git push -u origin main
```

Never commit:

- `carveloom-license-authority/private_seed.txt` (the offline signing seed);
- `android/key.properties`;
- `android/app/carveloom-release.jks`;
- the `carveloom-signing/` backup folder.

They are ignored locally and must be backed up offline. For GitHub Actions,
store the Android material as repository secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 carveloom-release.jks` |
| `ANDROID_STORE_PASSWORD` | keystore password |
| `ANDROID_KEY_PASSWORD` | key password |
| `ANDROID_KEY_ALIAS` | `carveloom` |

The workflow fails a tag build when these secrets are missing, so an official
release cannot silently be debug-signed.

## 2. Licensing model

- Linux builds: no trial and no licence gate. **Free.**
- Windows, macOS and Android builds: a 30-day trial starts on first launch.
  After that, the licence gate blocks the main screens until the licence is
  activated.
- Android: the one-time licence is bought through Google Play Billing. The
  product ID is `carveloom_studio_license` (overridable with
  `--dart-define=CARVELOOM_PLAY_PRODUCT_ID=...`). See
  [PLAY-BILLING.md](PLAY-BILLING.md).
- Windows and macOS: licence verification is offline using Ed25519. The public
  key is compiled into `lib/core/app_info.dart`.
- The private seed is kept outside the repository. Pass its path with `--seed`
  when issuing keys.

### Issue a key

```bash
cd carveloom-studio
dart run tool/license_cli.dart issue \
  --seed "/path/to/private_seed.txt" \
  --licensee "Customer name"
```

The `--licensee` value is optional. Do not put sensitive data in a licence key:
the buyer receives the full key, and the app stores it locally. The seed can
also be read from any path; keep it offline.

Verify a key:

```bash
dart run tool/license_cli.dart verify --key "CLS1..."
```

If the seed is lost, existing keys keep working but new keys cannot be issued
for that public key. Generate a new key pair, replace
`AppInfo.licencePublicKey`, and rebuild.

### Purchase link

For Windows and macOS the default button opens the publisher's mail app.
Replace it at build time:

```bash
flutter build windows --release \
  --dart-define=CARVELOOM_PURCHASE_URL=https://your-checkout.example/carveloom
```

Android uses Google Play Billing instead of that link. The upload APK/AAB must
be installed from a Play testing track (or Play) with the in-app product active.
The billing controller stores a local entitlement after Google Play confirms
the purchase, so the licensed app can work offline.

### Trial limitation

The trial is stored only in the app's private storage. Clearing app data or
reinstalling can start a new 30-day trial. This is a deliberate consequence of
the no-account / no-device-identifier privacy design. A purchased key can be
re-entered after reinstall. On Android, the Play purchase is tied to the Google
account and can be restored through Google Play; the local trial itself is still
per installation. If stronger trial enforcement is required, use a store-managed
trial or a server-side entitlement service — both change the privacy story and
must be disclosed.

## 3. Android signing

Local signing files:

```properties
# android/key.properties
storePassword=...
keyPassword=...
keyAlias=carveloom
storeFile=carveloom-release.jks
```

The keystore is at `android/app/carveloom-release.jks` and is ignored by Git.
The Gradle file falls back to the debug key if `key.properties` is absent. Use
the debug fallback only for local tests, never for a public build.

## 4. Build commands

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test

flutter build apk --release
flutter build appbundle --release
flutter build linux --release
flutter build windows --release      # run on Windows
flutter build macos --release        # run on macOS
```

Windows, macOS and Android release builds include the 30-day trial gate. Android
uses Google Play Billing for its one-time licence; Linux is free.

### A local Linux build environment

On a machine without system-wide GTK development packages, a local CMake/Ninja
and GTK include tree can be placed under `.toolchain/linux`. This is how the
delivery workstation built the Linux bundle; it is not needed on a normal
developer machine or in GitHub Actions. Do not commit `.toolchain/`.

The normal dependencies for Ubuntu/Mint are:

```bash
sudo apt-get update
sudo apt-get install -y clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev patchelf
```

### Linux packages

After `flutter build linux --release`:

```bash
scripts/package_linux.sh dist
```

This writes:

- `CarveLoom-Studio-1.0.0-linux-x86_64.tar.gz`
- `CarveLoom-Studio_1.0.0_amd64.deb`
- `SHA256SUMS-linux.txt`

## 5. GitHub Actions

`.github/workflows/build.yml` runs:

1. Flutter analysis and the full test suite.
2. Android APK and AAB (release-signed when secrets exist).
3. Linux build + tar.gz/deb packaging.
4. Windows release zip.
5. Universal macOS release zip (Flutter release builds use a universal
   binary by default).
6. On a tag `v*`, a GitHub Release with all artifacts and SHA-256 sums.

Create a release:

```bash
git tag v1.0.0
git push origin v1.0.0
```

The workflow uses Flutter 3.50.3 and Android SDK 36. `platform_serial` adds a
JitPack dependency for `usb-serial-for-android`; the repository is declared in
`android/build.gradle.kts`.

### Build warnings to expect

`platform_serial` currently applies the Kotlin Gradle Plugin directly. Flutter
prints a warning that a future Flutter version will require the plugin to use
Built-in Kotlin. This does not break Flutter 3.50.3. Replace the package with
an updated release when its author migrates.

## 6. Desktop notes

- **Windows:** the zip contains the `.exe`, DLLs, assets and the license/readme
  files. An installer or EV certificate is not configured. For public
  distribution, code-sign the executable/DLLs with your certificate.
- **macOS:** the app is ad-hoc signed. Gatekeeper will warn on first launch;
  notarisation requires an Apple Developer ID. The deployment target is macOS
  12.0. Flutter release builds are universal (arm64 + x86_64) by default.
- **Linux:** the tar.gz is portable. The `.deb` depends on GTK 3 runtime;
  Bluetooth LE needs BlueZ and a running D-Bus session.

No physical F90/DLC32 hardware was available in the delivery environment, so
serial/Wi-Fi/BLE transports are compiled but not hardware-tested. Use the
checklist below before calling a build fully qualified.

## 7. Hardware bench checklist

1. USB: enumerate the CH340/CP210x port, connect, send `?`, confirm position
   updates at 4 Hz. Confirm the laser is off during jogs.
2. Android USB: plug in OTG, accept the USB permission prompt, repeat.
3. Wi-Fi: test the firmware's TCP port and, if supported, WebSocket 81.
4. BLE: connect a known BLE UART module, test G-code plus `?`.
5. Jobs: start a tiny low-power raster job; confirm cancel sends a soft reset
   and stops the laser.
6. Limit switches, homing and Z travel: test at low speed with the laser off.
7. Z-layered relief: test the Z direction, clearance and final Z restore before
   putting a workpiece under the lens.
8. Validate the generated G-code preview coordinates against the real bed.

## 8. Privacy, safety and declarations

- [docs/legal/privacy-policy.md](legal/privacy-policy.md) (English + Bulgarian)
- [docs/legal/terms-of-service.md](legal/terms-of-service.md) (English + Bulgarian)
- [docs/SAFETY.md](SAFETY.md)
- [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md)
- [LICENSE](../LICENSE)

The formal privacy declaration for this app is in
`docs/legal/CarveLoom-Studio-Privacy-Policy-Declaration.html` (PDF and DOCX
copies are also provided).

## 9. Screenshots

Regenerate the README images with the official golden capture:

```bash
flutter test --update-goldens tool/screenshot_test.dart
```

The script uses the built-in simulator and the original demo artwork. It writes
English, Bulgarian and mobile-width images into `docs/screenshots/`.

The Google Play listing assets are in `docs/screenshots/play-store/`
(512 x 512 icon, 1024 x 500 feature graphic, 9:16 phone screenshots and
optional tablet screenshots). Regenerate the phone screenshots with:

```bash
flutter test --update-goldens tool/play_store_screenshots_test.dart
```

## 10. Before announcing a release

- Replace the default purchase URL or confirm the publisher licence mailbox for
  Windows/macOS. For Android, create and activate the one-time in-app product
  `carveloom_studio_license` in Play Console.
- Test a Google Play purchase and a restore with license-testing accounts before
  submitting the Play release for review.
- Bump `version:` in `pubspec.yaml` and the CI `APP_VERSION`.
- Rebuild, verify SHA-256 sums, and test on real hardware.
- Keep the Android keystore and licence seed backed up.
- Confirm the trial wording, price and licence terms are current.
