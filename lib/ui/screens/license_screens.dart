import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../../licensing/google_play_billing_controller.dart';
import '../../licensing/license_verifier.dart';
import '../theme/carveloom_theme.dart';
import '../utils/links.dart';
import '../widgets/common.dart';

String _licenseErrorKey(LicenseError? error) {
  return switch (error) {
    LicenseError.invalidFormat => 'licenseInvalidFormat',
    LicenseError.invalidSignature => 'licenseInvalidSignature',
    LicenseError.wrongProduct => 'licenseWrongProduct',
    LicenseError.wrongVersion => 'licenseWrongVersion',
    LicenseError.expired => 'licenseExpired',
    LicenseError.unsupportedPlan => 'licenseUnsupported',
    null => 'licenseActivationError',
  };
}

class ActivationCard extends StatefulWidget {
  const ActivationCard({super.key});

  @override
  State<ActivationCard> createState() => _ActivationCardState();
}

class _ActivationCardState extends State<ActivationCard> {
  final TextEditingController _key = TextEditingController();
  bool _busy = false;
  String? _errorKey;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final app = context.read<AppController>();
    final s = context.s;
    if (_key.text.trim().isEmpty) {
      setState(() => _errorKey = 'licenseInvalidFormat');
      return;
    }
    setState(() {
      _busy = true;
      _errorKey = null;
    });
    final result = await app.activateLicense(_key.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result.success) {
      _key.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('licenseActivated'))),
      );
    } else {
      setState(() => _errorKey = _licenseErrorKey(result.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final billing = context.watch<AppController>().billing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _key,
          maxLines: 2,
          minLines: 1,
          enabled: !_busy,
          onSubmitted: (_) => _busy ? null : _activate(),
          decoration: InputDecoration(
            labelText: s.t('licenseKey'),
            hintText: s.t('licenseKeyHint'),
          ),
        ),
        if (_errorKey != null) ...[
          const SizedBox(height: 8),
          Text(
            s.t(_errorKey!),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: BrandColors.danger,
                ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _activate,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.key_rounded, size: 18),
              label: Text(s.t('activateLicense')),
            ),
            if (billing == null)
              OutlinedButton.icon(
                onPressed: () => openExternal(
                  context,
                  AppInfo.purchaseUrl,
                  errorText: s.t('error'),
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(s.t('purchase')),
              ),
          ],
        ),
        if (billing != null) ...[
          const SizedBox(height: 10),
          _PlayBillingActions(billing: billing),
        ],
        const SizedBox(height: 9),
        Text(
          s.t(billing == null ? 'purchaseHint' : 'playPurchaseHint'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: BrandColors.muted,
                height: 1.35,
              ),
        ),
        const SizedBox(height: 5),
        Text(
          s.t('licenseOffline'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: BrandColors.muted,
              ),
        ),
      ],
    );
  }
}

class _PlayBillingActions extends StatelessWidget {
  const _PlayBillingActions({required this.billing});

  final GooglePlayBillingController billing;

  Widget _progress() {
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return AnimatedBuilder(
      animation: billing,
      builder: (context, _) {
        if (billing.isLoading) {
          return Row(
            children: [
              _progress(),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.t('playBillingLoading'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.muted,
                      ),
                ),
              ),
            ],
          );
        }
        final product = billing.product;
        final busy = billing.isBusy;
        final buyEnabled =
            billing.isAvailable && product != null && !busy;
        final restoreEnabled = billing.isAvailable && !busy;
        final message = billing.messageKey;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: buyEnabled ? billing.buy : null,
                  icon: billing.isPurchasing
                      ? _progress()
                      : const Icon(
                          Icons.shopping_cart_checkout_rounded,
                          size: 18,
                        ),
                  label: Text(
                    product == null
                        ? s.t('purchase')
                        : '${s.t('purchase')} · ${product.price}',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: restoreEnabled ? billing.restore : null,
                  icon: billing.isRestoring
                      ? _progress()
                      : const Icon(Icons.restore_rounded, size: 17),
                  label: Text(s.t('restorePurchase')),
                ),
              ],
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                s.t(message),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: billing.messageIsError
                          ? BrandColors.danger
                          : BrandColors.good,
                      height: 1.35,
                    ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class LicenseGateScreen extends StatelessWidget {
  const LicenseGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.6),
            radius: 1.2,
            colors: [Color(0xFF2B1C10), BrandColors.background],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 0),
                child: Row(
                  children: [
                    const BrandTitle(compact: true),
                    const Spacer(),
                    const LanguageMenu(),
                    IconButton(
                      tooltip: s.t('privacyTitle'),
                      icon: const Icon(Icons.privacy_tip_outlined),
                      onPressed: () => openExternal(
                        context,
                        AppInfo.privacyPolicyUrl,
                        errorText: s.t('error'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: BrandColors.card,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: BrandColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: BrandColors.orange.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Icons.lock_clock_rounded,
                                    color: BrandColors.orange,
                                  ),
                                ),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.t('trialEndedTitle'),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        s.t('trialLabel'),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: BrandColors.muted,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              s.t('trialEndedBody'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: BrandColors.muted,
                                    height: 1.5,
                                  ),
                            ),
                            const SizedBox(height: 18),
                            const ActivationCard(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LicenseScreen extends StatelessWidget {
  const LicenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.watch<AppController>();
    final access = app.access;
    final license = access.license;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('licenseSection')),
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
            if (app.freeOnLinux)
              SectionCard(
                title: s.t('freeOnLinux'),
                icon: Icons.public_rounded,
                child: Text(
                  s.t('freeOnLinuxBody'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              )
            else ...[
              SectionCard(
                title: s.t('licenseStatus'),
                icon: Icons.verified_user_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusPill(
                          label: access.isLicensed
                              ? s.t('licenseLabel')
                              : access.isTrial
                                  ? s.t('trialLabel')
                                  : s.t('trialExpiredLabel'),
                          color: access.isLicensed
                              ? BrandColors.good
                              : access.isTrial
                                  ? BrandColors.cyan
                                  : BrandColors.danger,
                        ),
                        const Spacer(),
                        if (app.isOnTrial)
                          Text(
                            s.t(
                              'trialDaysRemaining',
                              args: {'days': app.trialDaysRemaining},
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: BrandColors.muted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (access.isExpired)
                      Text(
                        s.t('licenseExpiredMessage'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: BrandColors.danger,
                            ),
                      )
                    else if (access.isTrial)
                      Text(
                        s.t('trialExplanation'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: BrandColors.muted,
                              height: 1.4,
                            ),
                      ),
                    if (license != null) ...[
                      const SizedBox(height: 14),
                      _DetailRow(label: s.t('licenseId'), value: license.id),
                      _DetailRow(
                        label: s.t('licensePlan'),
                        value: license.plan == 'lifetime'
                            ? s.t('lifetime')
                            : license.plan,
                      ),
                      if (license.licensee.isNotEmpty)
                        _DetailRow(
                          label: s.t('licensee'),
                          value: license.licensee,
                        ),
                      const SizedBox(height: 8),
                      Text(
                        s.t('licenseStoredLocal'),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: BrandColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
              SectionCard(
                title: s.t('manageLicense'),
                icon: Icons.key_rounded,
                child: ActivationCard(),
              ),
            ],
            SectionCard(
              title: s.t('privacyTitle'),
              icon: Icons.privacy_tip_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('privacySummary'),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 10),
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
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: BrandColors.muted,
                  ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
