import 'dart:async';
import 'dart:io';

import 'package:carveloom_studio/app.dart';
import 'package:carveloom_studio/core/app_controller.dart';
import 'package:carveloom_studio/licensing/access_service.dart';
import 'package:carveloom_studio/models/job_models.dart';
import 'package:carveloom_studio/services/design_controller.dart';
import 'package:carveloom_studio/services/machine_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Generates 9:16 phone screenshots for the Google Play store listing.
///
/// Run from the repository root:
///
///     flutter test --update-goldens tool/play_store_screenshots_test.dart
///
/// The current Play Console requires phone screenshots in 9:16 or 16:9.
/// This tool renders the Android-sized phone layout at 1080x1920.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('NotoSans');
    loader
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
    await loader.load();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await iconLoader.load();
  });

  testWidgets('capture Play Store phone screenshots', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 1920)
      ..devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'locale': 'en',
      'onboarding_done': true,
    });
    final preferences = await SharedPreferences.getInstance();
    final dir = Directory.systemTemp.createTempSync('carveloom_play_shot_');
    final app = AppController(
      preferences: preferences,
      accessService: AccessService(
        freeOnLinux: false,
        supportDirectory: dir,
      ),
      accessInfo: AccessInfo(
        kind: AccessKind.licensed,
        license: LicensePayload(
          id: 'play-store-demo',
          plan: 'lifetime',
          issued: DateTime.utc(2026, 12, 30),
          licensee: 'CarveLoom Studio',
        ),
      ),
      freeOnLinux: false,
      systemLocale: const Locale('en'),
    );
    final machine = MachineController(profileProvider: () => app.profile);
    final design = DesignController();
    addTearDown(() async {
      machine.dispose();
      design.dispose();
      app.dispose();
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    });
    await design.loadImage(
      File('assets/sample/demo.png').readAsBytesSync(),
      'demo.png',
      bedWidthMm: app.profile.bedWidthMm,
    );
    await machine.connectSimulator();

    final boundaryKey = GlobalKey();

    Future<void> settle() async {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 120));
    }

    Future<void> capture(String name) async {
      await settle();
      await expectLater(
        find.byKey(boundaryKey),
        matchesGoldenFile('../docs/screenshots/play-store/phone/$name.png'),
      );
    }

    Future<void> selectTab(int index) async {
      final navBars = find.byType(NavigationBar);
      if (navBars.evaluate().isNotEmpty) {
        tester.widget<NavigationBar>(navBars).onDestinationSelected!(index);
      } else {
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .onDestinationSelected!(index);
      }
      await tester.pump(const Duration(milliseconds: 50));
    }

    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider<AppController>.value(value: app),
            ChangeNotifierProvider<MachineController>.value(value: machine),
            ChangeNotifierProvider<DesignController>.value(value: design),
          ],
          child: const CarveLoomApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    await settle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    await selectTab(0);
    await tester.pump(const Duration(milliseconds: 400));
    await capture('design-en');

    await selectTab(1);
    await tester.pump(const Duration(milliseconds: 400));
    await capture('relief-en');

    await selectTab(2);
    await tester.pump(const Duration(milliseconds: 500));
    await capture('machine-en');

    await selectTab(3);
    await tester.pump(const Duration(milliseconds: 500));
    await capture('settings-en');

    await app.setLocale('bg');
    await tester.pump(const Duration(milliseconds: 350));

    await selectTab(0);
    await tester.pump(const Duration(milliseconds: 400));
    await capture('design-bg');

    await selectTab(1);
    await tester.pump(const Duration(milliseconds: 400));
    await capture('relief-bg');

    await selectTab(2);
    await tester.pump(const Duration(milliseconds: 500));
    await capture('machine-bg');

    await selectTab(3);
    await tester.pump(const Duration(milliseconds: 500));
    await capture('settings-bg');

    unawaited(machine.disconnect(silent: true));
    await tester.pump(const Duration(milliseconds: 300));
  });
}
