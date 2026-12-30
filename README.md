# CarveLoom Studio

**CarveLoom Studio** is a local, ad-free laser engraving control studio for
desktop and Android. It is built for the **Feungsake F90** laser module, the
**MKS DLC32 V2** GRBL controller and the **MKS TS35-R** touch screen, while
working with other GRBL 1.1-compatible 3-axis controllers.

It combines a GRBL machine console, a coordinate-aware artwork preview, image
and Unicode text preparation, a 3D relief workbench and offline licensing in one
application. Everything runs on your device: there are no accounts, no ads, no
analytics and no cloud service. On Android, optional licence purchases are
processed by Google Play.

| Design | 3D Relief |
|---|---|
| ![Design](docs/screenshots/design-en.png) | ![3D Relief](docs/screenshots/relief-en.png) |
| **Machine control** | **Settings** |
| ![Machine](docs/screenshots/machine-en.png) | ![Settings](docs/screenshots/settings-en.png) |
| **Български интерфейс** | **Android layout** |
| ![Bulgarian Design](docs/screenshots/design-bg.png) | ![Mobile Design](docs/screenshots/design-mobile-en.png) |

## Highlights

- **Windows, Linux Mint/Ubuntu, macOS and Android** versions from one Flutter
  codebase.
- **Seven interface languages:** English, Български, Русский, 中文, हिन्दी,
  Español and Français.
- **USB, Wi-Fi and Bluetooth LE** machine connections:
  - USB serial on Windows, Linux, macOS and Android (CDC, CH340, CP210x, FTDI,
    PL2303).
  - Wi-Fi TCP on the MKS DLC32 (commonly 8080 or 23) and WebSocket
    (`ws://<ip>:81/`, FluidNC-style).
  - BLE UART via Nordic UART, HM-10 and generic write + notify services.
  - A built-in **GRBL simulator** for demos without hardware.
- **Live machine state:** position in real time, state, feed/PWM, limit inputs,
  homing, unlock, soft reset, jog and direct move commands.
- **Coordinate preview:** bed grid, work origin, artwork bounds, machine
  envelope warning and a live laser crosshair.
- **Image studio:** import from device storage, adjust width/height with
  aspect lock, flat rotation, contrast, brightness, invert, dither, grayscale
  power or threshold engraving, power, speed, line spacing and raster detail.
- **Text studio:** type text or import `.txt`/`.md`, choose alignment, size,
  bold/italic, and rasterise with bundled OFL-licensed Noto fonts that cover
  Latin, Cyrillic, Chinese and Devanagari.
- **3D Relief workbench:** height-map preview, rotation/tilt controls, true
  millimetre STL export, height-map PNG export and an optional experimental
  Z-layered engraving mode.
- **Manual machine configuration:** work area and Z travel, work origin,
  set-origin-from-laser, limit switches, homing enable, axis inversion, jog
  speed, plus a raw GRBL command console.
- **No ads, no tracking, no accounts.** Images and text never leave the device.
- **Trial and licensing:** 30-day trial on Windows, macOS and Android;
  **free on Linux**; Android uses Google Play Billing for its one-time
  license, while Windows/macOS use Ed25519-verified offline keys.
- **Safety orientated:** confirmation before jobs, hold-to-fire laser test,
  laser-off on disconnect and clear warnings.

## Download and platforms

Official packages are attached to version tags by the GitHub Actions workflow
and appear on the
[Releases page](https://github.com/Rangel64603/carveloom-studio/releases).

| Platform | Package | Price |
|---|---|---|
| Linux Mint 22 / Ubuntu 24.04 (x86_64) | `.tar.gz` / `.deb` | **Free** |
| Windows 10/11 (x64) | `.zip` | 30-day trial, then license |
| macOS 12+ — Universal (Intel + Apple Silicon) | `.zip` | 30-day trial, then license |
| Android 7.0+ | `.apk` / `.aab` | 30-day trial, then Google Play Billing license |

> The GitHub Actions workflow produces these files on Windows, Linux, macOS and
> Android runners.

### Licensing

All paid builds start a 30-day trial on first launch. After that, the main
screens are blocked until the license is activated. 

On Android, the one-time license is bought through Google Play Billing. The
purchase is stored locally so the app can work offline, and it can be restored
after reinstalling or on another device using the same Google account. Open the
license screen and use **Restore purchase** if Google Play does not restore it
automatically. A manually issued offline license key can still be entered as an
alternative.

Windows and macOS use offline Ed25519 license keys; they do not contact a
license server. Their default **Buy license** button opens the publisher's
licence mailbox or a purchase page configured at build time:

```bash
flutter build windows --release \
  --dart-define=CARVELOOM_PURCHASE_URL=https://your-checkout.example/carveloom
```

License keys are signed with the publisher's offline Ed25519 key. The private
key is **not** in this repository. The Google Play product ID and Billing setup
are documented in [docs/PLAY-BILLING.md](docs/PLAY-BILLING.md); the general
issuance workflow is in [docs/PUBLISHING.md](docs/PUBLISHING.md).

Linux builds are free and skip the trial/license gate. This is intentional, not
a bug.

## Machine compatibility

- **Controller:** GRBL 1.1 protocol, 3 axes. MKS DLC32 V2 with the standard
  GRBL firmware is the primary target.
- **Laser:** Feungsake F90 90 W-class diode module (about 11 W optical,
  455 nm). The app only produces GRBL `M3`/`M5` commands with `S` values; it
  does not flash firmware.
- **Display:** MKS TS35-R is the controller's offline screen. It remains an
  independent operator interface. The app talks to the DLC32 through USB,
  Wi-Fi or a Bluetooth LE UART adapter.
- **Default profile:** 400 × 400 mm work area, 100 mm Z travel, 115200 baud,
  `$30 = 1000`, laser mode recommended. **Verify these values for your build**
  in **Machine → Work area / Work origin** before running a job.
- **Bluetooth:** MKS DLC32 V2 has no built-in Bluetooth radio. A BLE UART
  bridge or compatible module is required. Bluetooth serial ("SPP") modules
  often expose a normal USB serial port when paired on a desktop; choose that
  port in **USB serial**.
- **Wi-Fi:** depends on the controller firmware. Typical DLC32 ports are TCP
  8080 (MKS), TCP 23 (some GRBL/ESP32 builds) and WebSocket 81. The app supports
  both TCP and WebSocket.

### First connection

1. Install the USB-serial driver for your CH340/CP210x bridge (Linux and macOS
   usually ship it; Windows may need the vendor driver).
2. Connect the laser controller with a **data** USB cable. Close other laser
   programs.
3. Open **Machine → Connection**, choose **USB serial**, pick the port and
   connect.
4. Press **Read controller settings** to inspect the controller, or use the
   command console. `?` displays the status report. `$I` shows the firmware.
5. Set the correct work area and origin, home if your machine has limit
   switches, and test the laser with low power on scrap material.

Android asks for USB host permission the first time you connect. Android 11
and older may also ask for location permission for Bluetooth LE scans; Android
12+ uses the Bluetooth permissions without location.

## Using the Design tab

- **Import image** accepts PNG, JPEG, BMP, WebP and GIF. The file is decoded and
  processed locally.
- The picture is placed at the configured **work origin**. The bed preview
  shows the grid in millimetres, X/Y directions, the artwork rectangle, the
  work origin and the live laser position.
- Width and height can be locked to the image aspect ratio. Rotation is
  clockwise, −180° to +180°. Transparent image areas are flattened to white.
- Tone controls change contrast and brightness before grayscale conversion.
  **Invert** swaps dark and light.
- **Dither** produces a one-bit, Floyd–Steinberg pattered engraving;
  **Grayscale** varies the laser `S` value per pixel; **Threshold** burns
  pixels above a darkness limit. A lower raster detail setting makes smaller
  G-code and faster previews.
- **Send job** confirms safety, then streams GRBL lines with the controller's
  128-byte receive buffer in mind. **Cancel** sends a GRBL soft reset.
- **Export G-code** saves a normal `.gcode` file. The file header contains the
  app name and generation settings.

## Using the 3D Relief tab

The relief view converts the processed grayscale image into a height field:
white is high and black is low. This is a 3D rendering of light and shadow, not
a 3D scan of an object.

- **Relief depth** is used for the STL model, in millimetres.
- **Export STL model** creates a watertight binary STL plate with a real
  millimetre height field. It can be viewed or 3D printed.
- **Export height map** saves the grayscale PNG used for the relief.
- **Z-layered engraving** (experimental) turns the image into up to 12 depth
  layers. Each layer sends a `G0 Z` step and a reduced raster mask; a final
  move restores the work-origin Z. The default is off. If it is off, the 3D
  tab sends the normal shaded job from the Design tab.
- The Z preview exaggerates height for visibility. The STL and the Z steps use
  real millimetres.

> **Z safety:** Check the actual Z clearance and focus before using layered
> relief. A wrong layer count, step or origin can drive the lens into the
> workpiece. The default profile assumes Z+ is up and Z0 is at the configured
> work origin. Use the minimum layer depth needed and keep a hand near the
> power switch for the first test.

## Machine settings

The Machine tab exposes:

- **Work area:** X/Y width, Z travel, jog speed and matching GRBL travel
  limits.
- **Work origin:** machine-coordinate X/Y/Z offset, **Use current position**,
  **Go to origin** and absolute move-to fields.
- **Limit switches and homing:** soft limits, hard limits, homing cycle,
  homing direction inversion and an explicit **Apply to controller** action.
- **Jog:** selectable step 0.1, 1, 10 or 50 mm; X/Y pad and Z axis.
- **Laser test:** adjustable test power and a hold-to-fire button. Releasing
  the button sends `M5`.
- **Command console:** raw GRBL lines, firmware detection and the recent
  response log.

The **Apply to controller** action writes GRBL settings with a confirmation
dialog. It is intentionally not automatic. Do not apply values that do not
match your machine.

## Privacy

- No analytics, advertising, tracker or crash-reporting SDKs.
- No account, email address or personal profile is required to run the app.
- Images, text and settings stay on the device.
- The network is used for a Wi-Fi machine connection, BLE scanning/connection,
  Google Play Billing purchases/restores on Android and links you explicitly
  open.
- Offline license keys are verified on the device. Google Play processes the
  payment and account data for an Android purchase; the app stores only the
  product/order identifier and purchase date needed to unlock the license.
- Android cloud backup and device-to-device transfer are disabled.

Read the full [privacy policy](docs/legal/privacy-policy.md), the
[Terms of Service](docs/legal/terms-of-service.md) and the
[formal privacy declaration](docs/legal/CarveLoom-Studio-Privacy-Policy-Declaration.pdf).

## Safety

This software controls a laser. Read
[docs/SAFETY.md](docs/SAFETY.md) before using the machine. Wear certified laser
safety glasses, enclose the machine, ventilate, keep a fire extinguisher nearby
and never leave a laser job unattended. The software is provided with no
warranty; see [LICENSE](LICENSE).

## Building from source

Prerequisites:

- Flutter **3.50.3** (Dart 3.14) or a compatible newer stable.
- Android: Android SDK 36, JDK 17 or 21.
- Linux: `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`,
  `patchelf`, and the usual Flutter Linux desktop dependencies.
- Windows: Visual Studio 2022 with "Desktop development with C++".
- macOS: Xcode with command-line tools.

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test

# Linux (free)
flutter build linux --release

# Android (trial + Google Play Billing)
flutter build apk --release
flutter build appbundle --release

# Run on a connected machine
flutter run -d linux
```

The official build matrix is in `.github/workflows/build.yml`. Local build
notes are in [docs/PUBLISHING.md](docs/PUBLISHING.md).

### Android signing

Create `android/key.properties` from the template and place the keystore at the
path it references:

```properties
storePassword=...
keyPassword=...
keyAlias=carveloom
storeFile=carveloom-release.jks
```

`key.properties` and `*.jks` are ignored by Git. Without them, the Gradle file
falls back to the debug key, which is **not** acceptable for a public release.

### License authority

```bash
dart run tool/license_cli.dart issue \
  --seed "/path/to/private_seed.txt" \
  --licensee "Customer name (optional)"
```

The seed must match the public key compiled into the app. See
[docs/PUBLISHING.md](docs/PUBLISHING.md).

## Current verification and limitations

- Screenshots in this README are generated from the real Flutter UI with
  `tool/screenshot_test.dart`.
- Unit tests cover GRBL status parsing, image import/tone/alpha handling,
  G-code generation (including Z layers), STL topology/count checks, trial
  timing, clock rollback, offline license activation and local Google Play
  entitlement persistence.
- Widget tests cover the shell, the expired-trial gate and all four tabs at
  desktop and phone width in all seven languages (no render overflows).
- **Physical hardware was not available in this build environment.** Serial,
  Wi-Fi and BLE transports were implemented against their native APIs and are
  ready for bench testing, but they have not been proven on a physical F90 /
  DLC32 combination. Test at low power on scrap material first.
- Bluetooth requires an external BLE UART bridge; MKS DLC32 V2 does not include
  Bluetooth.
- Wi-Fi access depends on firmware. Some DLC32 firmware variants need a
  different TCP/WebSocket port or a Wi-Fi-enabled build.
- The 3D feature is a **2.5D relief** workflow. It does not create a true 3D
  scan, and layered engraving is experimental.
- The trial is stored locally per installation. Clearing app data or
  reinstalling can reset the trial; this is a deliberate privacy trade-off (no
  device identifiers or accounts). A valid license key can be re-entered.
- Google Play Billing is integrated for Android. The one-time product must be
  created and activated in the publisher's Play Console; its product ID is
  `carveloom_studio_license`. Store listings and prices are publisher-operated.
  Windows/macOS can still use the external purchase link or offline keys.

## License and credits

CarveLoom Studio is **source-available**, not OSI open-source. Linux is free;
Windows, macOS and Android require a license after the 30-day trial. Android
uses Google Play Billing; Windows and macOS use offline license keys. See
[LICENSE](LICENSE).

Third-party notices and licenses are in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and in the app's license
screen. Bundled Noto fonts are under the SIL Open Font License 1.1.

CarveLoom Studio is an independent project and is not affiliated with
Feungsake, Makerbase (MKS), or the GRBL project. Product names are used only
to describe compatibility.
