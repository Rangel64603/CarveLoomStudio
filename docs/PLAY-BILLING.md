# Google Play Billing — CarveLoom Studio

CarveLoom Studio Android keeps the offline 30-day trial. After the trial, the
one-time licence is purchased through Google Play Billing. The entitlement is
stored locally after Google Play confirms the purchase, so the app can continue
to work offline. A manual offline licence key remains an alternative.

## Product

Create one **one-time managed product** in Play Console with this exact ID:

```text
carveloom_studio_license
```

- Product type: managed product (one-time purchase; **not** a subscription)
- Name: `CarveLoom Studio License`
- Price: set your price in Play Console
- Status: **Active**

The ID is compiled into the app as `AppInfo.playLicenseProductId`. It can be
overridden for a test build with:

```bash
flutter build appbundle --release \
  --dart-define=CARVELOOM_PLAY_PRODUCT_ID=your_product_id
```

If you change the ID, create the same product ID in Play Console and activate
it before testing.

## Play Console setup

1. Create the app record for package `com.carveloom.carveloom_studio` and
   upload `build/app/outputs/bundle/release/app-release.aab` to **Closed
   testing** (or **Internal testing** for a quick check).
2. Open **Monetize with Play → Products → In-app products → Create product**.
3. Use the product ID `carveloom_studio_license`, choose a one-time product,
   set the price and activate it.
4. Under **Setup → License testing**, add the Google accounts that will make
   test purchases. License testers can complete test purchases without being
   charged.
5. Publish the closed-testing release. Install the app from the Play testing
   link, sign in with a tester account and open the licence screen.

If Play Console asks for a payments profile, complete it under **Setup →
Payments profile** before activating a paid product.

The app shows the local price supplied by Google Play. If the product is not
available, the licence screen explains that the product is not configured yet.

## Purchase and restore

- **Buy license** starts Google Play Billing for the one-time product.
- Google Play confirms the purchase; the app acknowledges it and stores a local
  entitlement containing only the product/order identifier and purchase time.
- **Restore purchase** queries Google Play for an existing one-time purchase.
  The app also restores automatically on startup.
- If the user cancels, the pending/error state is shown without unlocking the
  app.
- A purchase is completed with `completePurchase`, which acknowledges it in
  Google Play. The local entitlement is stored only after the purchase is
  reported as purchased or restored.

The Billing code lives in:

- `lib/licensing/google_play_billing_controller.dart`
- `lib/licensing/access_service.dart` (local entitlement store)
- `lib/ui/screens/license_screens.dart` (buy/restore UI)

## Android 14-day closed testing

For a personal Play Console account created after 13 November 2023, production
access requires a closed test with at least 12 testers opted in continuously for
at least 14 days. Internal testing does not satisfy that requirement.

- Use the closed-testing track for the 14-day test.
- Add the same testers under **License testing** so in-app test purchases are
  free.
- The testers need Google accounts; the same 12 testers can test multiple apps
  in parallel.
- After the requirement is met, apply for production access in the Play Console
  dashboard.

## Data safety and privacy

Google Play processes payment and account data. The app receives only product,
order and purchase-time data needed for the local entitlement. The privacy
policy and the formal privacy declaration in `docs/legal/` describe this.
In the Play Console Data safety form, declare the purchase-related data that
Google Play Billing processes.

## Building

```bash
flutter pub get
flutter test
flutter build appbundle --release
```

The signed AAB is written to:

```text
build/app/outputs/bundle/release/app-release.aab
```

If an earlier AAB with the same version code was already uploaded to Play,
increase `version:` in `pubspec.yaml` (or pass `--build-name`/`--build-number`)
before building.
