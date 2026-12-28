import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../theme/carveloom_theme.dart';
import '../utils/links.dart';
import '../widgets/common.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.watch<AppController>();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.65),
            radius: 1.25,
            colors: [Color(0xFF213549), BrandColors.background],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 610),
                child: Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: BrandColors.card.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: BrandColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BrandMark(size: 64),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppInfo.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontSize: 26),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  s.t('tagline'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(color: BrandColors.muted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        s.t('onboardingTitle'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.t('onboardingBody'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: BrandColors.muted,
                              height: 1.55,
                            ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BrandColors.danger.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: BrandColors.danger.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: BrandColors.danger,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                s.t('onboardingSafety'),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      height: 1.45,
                                      color: BrandColors.text,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          Text(
                            s.t('onboardingLanguage'),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: BrandColors.muted),
                          ),
                          LanguageMenu(filled: true),
                          OutlinedButton.icon(
                            onPressed: () => openExternal(
                              context,
                              AppInfo.safetyUrl,
                              errorText: s.t('error'),
                            ),
                            icon: const Icon(Icons.shield_outlined, size: 18),
                            label: Text(s.t('onboardingSafetyButton')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: app.completeOnboarding,
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: Text(s.t('onboardingAccept')),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.t('licenseOffline'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: BrandColors.muted,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
