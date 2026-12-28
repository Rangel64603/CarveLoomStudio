import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../theme/carveloom_theme.dart';
import '../utils/links.dart';
import '../widgets/common.dart';
import 'help_screen.dart';
import 'license_screens.dart';
import 'privacy_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.watch<AppController>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        SectionCard(
          title: s.t('language'),
          subtitle: s.t('languageSubtitle'),
          icon: Icons.translate_rounded,
          child: Align(
            alignment: Alignment.centerLeft,
            child: const LanguageMenu(filled: true),
          ),
        ),
        SectionCard(
          title: s.t('licenseSection'),
          icon: Icons.verified_user_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (app.freeOnLinux)
                Text(
                  s.t('freeOnLinuxBody'),
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else ...[
                Row(
                  children: [
                    StatusPill(
                      label: app.isLicensed
                          ? s.t('licenseLabel')
                          : app.isOnTrial
                              ? s.t('trialLabel')
                              : s.t('trialExpiredLabel'),
                      color: app.isLicensed
                          ? BrandColors.good
                          : app.isOnTrial
                              ? BrandColors.cyan
                              : BrandColors.danger,
                    ),
                    const SizedBox(width: 9),
                    if (app.isOnTrial)
                      Flexible(
                        child: Text(
                          s.t(
                            'trialDaysRemaining',
                            args: {'days': app.trialDaysRemaining},
                          ),
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: BrandColors.muted),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  app.freeOnLinux
                      ? s.t('freeOnLinuxBody')
                      : s.t('trialExplanation'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.muted,
                        height: 1.4,
                      ),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LicenseScreen(),
                  ),
                ),
                icon: const Icon(Icons.key_rounded, size: 17),
                label: Text(s.t('manageLicense')),
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('privacyTitle'),
          subtitle: s.t('privacySummary'),
          icon: Icons.shield_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _PrivacyLine(text: s.t('privacyNoAds')),
              _PrivacyLine(text: s.t('privacyLocalFiles')),
              _PrivacyLine(text: s.t('privacyNetwork')),
              _PrivacyLine(text: s.t('privacyLicense')),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PrivacyScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.privacy_tip_outlined, size: 16),
                    label: Text(s.t('privacyPolicy')),
                  ),
                  TextButton.icon(
                    onPressed: () => openExternal(
                      context,
                      AppInfo.privacyPolicyUrl,
                      errorText: s.t('error'),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: Text(s.t('privacyFullPolicy')),
                  ),
                ],
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('about'),
          icon: Icons.auto_awesome_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const BrandMark(size: 54),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppInfo.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.t('tagline'),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: BrandColors.muted,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.t('appDescription'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: BrandColors.muted,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                s.t('appVersion', args: {'version': AppInfo.version}),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: BrandColors.muted,
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HelpScreen(),
                      ),
                    ),
                    child: Text(s.t('help')),
                  ),
                  TextButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: AppInfo.name,
                      applicationVersion: AppInfo.version,
                      applicationIcon: const Padding(
                        padding: EdgeInsets.all(8),
                        child: BrandMark(size: 54),
                      ),
                      applicationLegalese: AppInfo.copyright,
                    ),
                    child: Text(s.t('thirdPartyLicenses')),
                  ),
                  TextButton(
                    onPressed: () => openExternal(
                      context,
                      AppInfo.projectUrl,
                      errorText: s.t('error'),
                    ),
                    child: Text(s.t('projectPage')),
                  ),
                  TextButton(
                    onPressed: () => openExternal(
                      context,
                      AppInfo.safetyUrl,
                      errorText: s.t('error'),
                    ),
                    child: Text(s.t('safetyGuide')),
                  ),
                  TextButton(
                    onPressed: () => openExternal(
                      context,
                      'mailto:${AppInfo.supportEmail}?subject=CarveLoom%20Studio%20support',
                      errorText: s.t('error'),
                    ),
                    child: Text(s.t('support')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 15,
              color: BrandColors.good,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BrandColors.muted,
                    height: 1.35,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
