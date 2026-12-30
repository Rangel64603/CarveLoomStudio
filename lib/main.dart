import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_controller.dart';
import 'core/app_info.dart';
import 'licensing/access_service.dart';
import 'licensing/google_play_billing_controller.dart';
import 'services/design_controller.dart';
import 'services/machine_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerLicences();
  final preferences = await SharedPreferences.getInstance();
  final support = await getApplicationSupportDirectory();
  final freeOnLinux = !kIsWeb && Platform.isLinux;
  final accessService = AccessService(
    freeOnLinux: freeOnLinux,
    supportDirectory: support,
  );
  final accessInfo = await accessService.initialize();
  final app = AppController(
    preferences: preferences,
    accessService: accessService,
    accessInfo: accessInfo,
    freeOnLinux: freeOnLinux,
    systemLocale: WidgetsBinding.instance.platformDispatcher.locale,
  );
  GooglePlayBillingController? billing;
  if (!kIsWeb && Platform.isAndroid) {
    billing = GooglePlayBillingController(
      onPurchase: app.activateGooglePlayPurchase,
    );
    app.billing = billing;
    unawaited(billing.initialize());
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: app),
        ChangeNotifierProvider<MachineController>(
          create: (_) => MachineController(
            profileProvider: () => app.profile,
          ),
        ),
        ChangeNotifierProvider<DesignController>(
          create: (_) => DesignController(),
        ),
      ],
      child: const CarveLoomApp(),
    ),
  );
}

void _registerLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final asset in const [
      'assets/licenses/OFL-NotoSans.txt',
      'assets/licenses/OFL-NotoCJK.txt',
    ]) {
      try {
        final text = await rootBundle.loadString(asset);
        yield LicenseEntryWithLineBreaks(['Noto Sans / Noto Sans CJK'], text);
      } catch (_) {
        // The asset bundle used by some tests does not contain font licences.
      }
    }
    try {
      final text = await rootBundle.loadString('assets/licenses/CarveLoom-Studio-License.txt');
      yield LicenseEntryWithLineBreaks([AppInfo.name], text);
    } catch (_) {
      // No application licence asset in this build.
    }
  });
}
