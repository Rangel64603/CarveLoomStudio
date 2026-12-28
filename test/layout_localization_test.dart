import 'dart:io';

import 'package:carveloom_studio/app.dart';
import 'package:carveloom_studio/core/app_controller.dart';
import 'package:carveloom_studio/licensing/access_service.dart';
import 'package:carveloom_studio/models/job_models.dart';
import 'package:carveloom_studio/services/design_controller.dart';
import 'package:carveloom_studio/services/machine_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds every tab at desktop and phone width in all seven interface
/// languages. It fails on render overflows or other framework exceptions.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final text = FontLoader('NotoSans')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Medium.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
    await text.load();
    final cjk = FontLoader('NotoSansSC')
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-Regular.otf'));
    await cjk.load();
    final devanagari = FontLoader('NotoSansDevanagari')
      ..addFont(rootBundle.load('assets/fonts/NotoSansDevanagari-Regular.ttf'));
    await devanagari.load();
    // The console asks for the platform monospace family; provide a glyph font
    // so the layout test measures text instead of the square test glyphs.
    final mono = FontLoader('monospace')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    await mono.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  testWidgets('all languages and tabs fit desktop and phone layouts',
      (tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'locale': 'en',
      'onboarding_done': true,
    });
    final preferences = await SharedPreferences.getInstance();
    final support = Directory.systemTemp.createTempSync('carveloom_layout_');
    final app = AppController(
      preferences: preferences,
      accessService: AccessService(freeOnLinux: true, supportDirectory: support),
      accessInfo: const AccessInfo(kind: AccessKind.free),
      freeOnLinux: true,
      systemLocale: const Locale('en'),
    );
    final machine = MachineController(profileProvider: () => app.profile);
    final design = DesignController();
    addTearDown(() {
      machine.dispose();
      design.dispose();
      app.dispose();
      if (support.existsSync()) support.deleteSync(recursive: true);
    });
    await design.loadImage(
      File('assets/sample/demo.png').readAsBytesSync(),
      'demo.png',
      bedWidthMm: app.profile.bedWidthMm,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppController>.value(value: app),
          ChangeNotifierProvider<MachineController>.value(value: machine),
          ChangeNotifierProvider<DesignController>.value(value: design),
        ],
        child: const CarveLoomApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    for (final size in const [Size(1440, 900), Size(360, 800)]) {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final code in const ['en', 'bg', 'ru', 'zh', 'hi', 'es', 'fr']) {
        await app.setLocale(code);
        await tester.pump(const Duration(milliseconds: 100));
        for (var tab = 0; tab < 4; tab++) {
          if (find.byType(NavigationRail).evaluate().isNotEmpty) {
            final rail = tester.widget<NavigationRail>(
              find.byType(NavigationRail),
            );
            rail.onDestinationSelected!(tab);
          } else {
            final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
            bar.onDestinationSelected!(tab);
          }
          await tester.pump(const Duration(milliseconds: 120));
          final exception = tester.takeException();
          expect(
            exception,
            isNull,
            reason: 'Layout error at ${size.width.toInt()}px, $code, tab $tab: '
                '$exception',
          );
        }
      }
    }
  });
}
