import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../theme/carveloom_theme.dart';
import '../utils/links.dart';
import '../widgets/common.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('privacyTitle')),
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
            SectionCard(
              title: s.t('privacyTitle'),
              icon: Icons.privacy_tip_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('privacyNoCollection'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _point(s.t('privacyNoTracking')),
                  _point(s.t('privacyNoAds')),
                  _point(s.t('privacyLocalFiles')),
                  _point(s.t('privacyNetwork')),
                  _point(s.t('privacyTrialAndLicense')),
                  _point(s.t('licenseOffline')),
                  _point(s.t('privacyContact')),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: () => openExternal(
                context,
                AppInfo.privacyPolicyUrl,
                errorText: s.t('error'),
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: Text(s.t('privacyFullPolicy')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _point(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.circle,
            size: 5,
            color: BrandColors.orange,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                height: 1.4,
                color: BrandColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
