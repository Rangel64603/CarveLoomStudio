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

/// Generates the screenshots used by the README and release notes.
///
/// Run explicitly (it is intentionally outside test/ so `flutter test` does
/// not regenerate files on every run):
///
///     flutter test tool/screenshot_test.dart
void main() {

Future<void> selectTab(WidgetTester tester, int index) async {
  final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
  rail.onDestinationSelected!(index);
  await tester.pump(const Duration(milliseconds: 50));
}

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

  testWidgets('capture desktop and mobile product screenshots', (tester) async {
    tester.view
      ..physicalSize = const Size(1440, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'locale': 'en',
      'onboarding_done': true,
    });
    final preferences = await SharedPreferences.getInstance();
    final dir = Directory.systemTemp.createTempSync('carveloom_shot_');
    final app = AppController(
      preferences: preferences,
      accessService: AccessService(freeOnLinux: true, supportDirectory: dir),
      accessInfo: const AccessInfo(kind: AccessKind.free),
      freeOnLinux: true,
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
        matchesGoldenFile('../docs/screenshots/$name.png'),
      );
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
    await capture('design-en');

    await selectTab(tester, 1);
    await tester.pump(const Duration(milliseconds: 400));
    await capture('relief-en');

    await selectTab(tester, 2);
    await tester.pump(const Duration(milliseconds: 500));
    await capture('machine-en');

    await selectTab(tester, 3);
    await tester.pump(const Duration(milliseconds: 500));
    await capture('settings-en');

    await app.setLocale('bg');
    await tester.pump(const Duration(milliseconds: 350));
    await selectTab(tester, 0);
    await tester.pump(const Duration(milliseconds: 400));
    await capture('design-bg');

    // A phone-sized render of the same design page.
    tester.view
      ..physicalSize = const Size(430, 900)
      ..devicePixelRatio = 1;
    await app.setLocale('en');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));
    await capture('design-mobile-en');

    unawaited(machine.disconnect(silent: true));
    await tester.pump(const Duration(milliseconds: 300));
  });
}
