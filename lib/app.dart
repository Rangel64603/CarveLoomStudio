import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_controller.dart';
import 'core/app_info.dart';
import 'l10n/app_strings.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/license_screens.dart';
import 'ui/screens/welcome_screen.dart';
import 'ui/theme/carveloom_theme.dart';

class CarveLoomApp extends StatelessWidget {
  const CarveLoomApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: CarveLoomTheme.dark(),
      locale: app.locale,
      supportedLocales: AppStrings.supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AppGate(),
    );
  }
}

class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    if (!app.onboardingDone) return const WelcomeScreen();
    if (!app.hasAccess) return const LicenseGateScreen();
    return const HomeShell();
  }
}
