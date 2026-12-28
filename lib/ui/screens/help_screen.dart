import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../utils/links.dart';
import '../widgets/common.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('helpTitle')),
        leading: IconButton(
          tooltip: s.t('back'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _helpCard(
              context,
              Icons.usb_rounded,
              'helpConnectTitle',
              'helpConnectBody',
            ),
            _helpCard(
              context,
              Icons.wifi_rounded,
              'helpWifiTitle',
              'helpWifiBody',
            ),
            _helpCard(
              context,
              Icons.bluetooth_rounded,
              'helpBleTitle',
              'helpBleBody',
            ),
            _helpCard(
              context,
              Icons.image_outlined,
              'helpDesignTitle',
              'helpDesignBody',
            ),
            _helpCard(
              context,
              Icons.view_in_ar_rounded,
              'helpReliefTitle',
              'helpReliefBody',
            ),
            _helpCard(
              context,
              Icons.workspace_premium_outlined,
              'helpTrialTitle',
              'helpTrialBody',
            ),
            _helpCard(
              context,
              Icons.warning_amber_rounded,
              'helpSafetyTitle',
              'helpSafetyBody',
            ),
            OutlinedButton.icon(
              onPressed: () => openExternal(
                context,
                AppInfo.safetyUrl,
                errorText: s.t('error'),
              ),
              icon: const Icon(Icons.shield_outlined, size: 17),
              label: Text(s.t('helpReadMore')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _helpCard(
    BuildContext context,
    IconData icon,
    String titleKey,
    String bodyKey,
  ) {
    final s = context.s;
    return SectionCard(
      title: s.t(titleKey),
      icon: icon,
      child: Text(
        s.t(bodyKey),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
