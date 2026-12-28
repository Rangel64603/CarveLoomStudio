import 'dart:io';

import 'package:carveloom_studio/app.dart';
import 'package:carveloom_studio/core/app_controller.dart';
import 'package:carveloom_studio/licensing/access_service.dart';
import 'package:carveloom_studio/models/job_models.dart';
import 'package:carveloom_studio/services/design_controller.dart';
import 'package:carveloom_studio/services/machine_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _controller({
  required AccessInfo access,
  bool free = false,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'locale': 'en',
    'onboarding_done': true,
    ...prefs,
  });
  final preferences = await SharedPreferences.getInstance();
  final dir = Directory.systemTemp.createTempSync('carveloom_widget_');
  final app = AppController(
    preferences: preferences,
    accessService: AccessService(
      freeOnLinux: free,
      supportDirectory: dir,
      clock: () => DateTime.utc(2026, 1, 1),
    ),
    accessInfo: access,
    freeOnLinux: free,
    systemLocale: const Locale('en'),
  );
  return app;
}

Widget _app(AppController app) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AppController>.value(value: app),
      ChangeNotifierProvider<MachineController>(
        create: (_) => MachineController(profileProvider: () => app.profile),
      ),
      ChangeNotifierProvider<DesignController>(
        create: (_) => DesignController(),
      ),
    ],
    child: const CarveLoomApp(),
  );
}

void main() {
  testWidgets('shows the main shell with all seven languages available', (
    tester,
  ) async {
    final app = await _controller(
      access: const AccessInfo(kind: AccessKind.free),
      free: true,
    );
    await tester.pumpWidget(_app(app));
    await tester.pumpAndSettle();
    expect(find.text('CarveLoom Studio'), findsWidgets);
    expect(find.text('Design'), findsWidgets);

    await tester.tap(find.byIcon(Icons.translate_rounded).first);
    await tester.pumpAndSettle();
    for (final name in ['English', 'Български', 'Русский', '中文', 'हिन्दी', 'Español', 'Français']) {
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('an expired paid installation shows the licence gate', (
    tester,
  ) async {
    final app = await _controller(
      access: const AccessInfo(kind: AccessKind.expired),
    );
    await tester.pumpWidget(_app(app));
    await tester.pumpAndSettle();
    expect(find.text('Trial ended'), findsOneWidget);
    expect(find.text('Activate license'), findsOneWidget);
    expect(find.text('Design'), findsNothing);
  });
}
