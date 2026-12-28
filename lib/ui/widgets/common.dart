import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../core/app_info.dart';
import '../../l10n/app_strings.dart';
import '../../services/machine_controller.dart';
import '../theme/carveloom_theme.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/branding/app_icon.png',
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BrandMark(size: compact ? 26 : 34),
        const SizedBox(width: 9),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppInfo.name,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: compact ? 15 : 18,
                    letterSpacing: -0.2,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 16),
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: BrandColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BrandColors.border),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: BrandColors.orange, size: 19),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: BrandColors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: 13),
            Material(type: MaterialType.transparency, child: child),
          ],
        ),
      ),
    );
  }
}

class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
    this.valueText,
    this.enabled = true,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final int? divisions;
  final String? valueText;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Text(
              valueText ??
                  (value == value.roundToDouble()
                      ? value.round().toString()
                      : value.toStringAsFixed(2)),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: BrandColors.orangeBright,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            activeTrackColor: BrandColors.orange,
            inactiveTrackColor: BrandColors.border,
            thumbColor: BrandColors.orangeBright,
            overlayColor: BrandColors.orange.withValues(alpha: 0.16),
          ),
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, size: 13, color: color)
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: BrandColors.orange.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: BrandColors.orange.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(icon, color: BrandColors.orange, size: 30),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                body,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: BrandColors.muted,
                      height: 1.4,
                    ),
              ),
              if (action != null) ...[
                const SizedBox(height: 14),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NumberField extends StatefulWidget {
  const NumberField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.decimals = 2,
    this.suffixText,
    this.min,
    this.max,
    this.enabled = true,
    this.helperText,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final int decimals;
  final String? suffixText;
  final double? min;
  final double? max;
  final bool enabled;
  final String? helperText;

  @override
  State<NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<NumberField> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  String _format(double value) {
    if (widget.decimals == 0) return value.round().toString();
    return value.toStringAsFixed(widget.decimals);
  }

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.value));
    _focus = FocusNode()..addListener(_onFocus);
  }

  @override
  void didUpdateWidget(covariant NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus &&
        (oldWidget.value != widget.value || oldWidget.decimals != widget.decimals)) {
      _controller.text = _format(widget.value);
    }
  }

  void _onFocus() {
    if (_focus.hasFocus) return;
    final parsed = double.tryParse(_controller.text.replaceAll(',', '.'));
    if (parsed == null) {
      _controller.text = _format(widget.value);
    } else {
      final clamped = widget.min != null || widget.max != null
          ? parsed.clamp(
              widget.min ?? double.negativeInfinity,
              widget.max ?? double.infinity,
            ).toDouble()
          : parsed;
      _controller.text = _format(clamped);
      widget.onChanged(clamped);
    }
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focus,
      enabled: widget.enabled,
      keyboardType: TextInputType.numberWithOptions(
        decimal: widget.decimals > 0,
      ),
      textInputAction: TextInputAction.done,
      onChanged: (value) {
        final parsed = double.tryParse(value.replaceAll(',', '.'));
        if (parsed == null) return;
        final clamped = widget.min != null || widget.max != null
            ? parsed.clamp(
                widget.min ?? double.negativeInfinity,
                widget.max ?? double.infinity,
              ).toDouble()
            : parsed;
        widget.onChanged(clamped);
      },
      onSubmitted: (_) => _focus.unfocus(),
      decoration: InputDecoration(
        labelText: widget.label,
        suffixText: widget.suffixText,
        helperText: widget.helperText,
        helperMaxLines: 2,
      ),
    );
  }
}

class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key, this.filled = false});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return PopupMenuButton<String>(
      tooltip: context.s.t('language'),
      initialValue: app.localeCode,
      onSelected: app.setLocale,
      color: BrandColors.cardHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: BrandColors.border),
      ),
      itemBuilder: (context) => AppStrings.languageNames.entries
          .map(
            (entry) => PopupMenuItem<String>(
              value: entry.key,
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    child: entry.key == app.localeCode
                        ? const Icon(
                            Icons.check,
                            size: 17,
                            color: BrandColors.orange,
                          )
                        : null,
                  ),
                  Text(entry.value),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: filled
            ? BoxDecoration(
                color: BrandColors.card,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: BrandColors.border),
              )
            : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.translate_rounded, size: 19),
            if (filled) ...[
              const SizedBox(width: 7),
              Text(
                AppStrings.languageNames[app.localeCode] ?? app.localeCode,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ConnectionChip extends StatelessWidget {
  const ConnectionChip({super.key, required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final machine = context.watch<MachineController>();
    final s = context.s;
    final phase = machine.phase;
    final (label, color, icon) = switch (phase) {
      ConnectionPhase.connected => (
          s.t('connectionConnected'),
          BrandColors.good,
          Icons.usb_rounded,
        ),
      ConnectionPhase.connecting => (
          s.t('connectionConnecting'),
          BrandColors.cyan,
          Icons.sync_rounded,
        ),
      ConnectionPhase.error => (
          s.t('connectionError'),
          BrandColors.danger,
          Icons.error_outline_rounded,
        ),
      ConnectionPhase.disconnected => (
          s.t('connectionDisconnected'),
          BrandColors.muted,
          Icons.power_off_rounded,
        ),
    };
    return Tooltip(
      message: s.t('connectionChipTooltip'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 9 : 11,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: BrandColors.card,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: BrandColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              if (!compact) ...[
                const SizedBox(width: 7),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class JobProgressCard extends StatelessWidget {
  const JobProgressCard({super.key});

  @override
  Widget build(BuildContext context) {
    final machine = context.watch<MachineController>();
    if (!machine.jobActive) return const SizedBox.shrink();
    final s = context.s;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BrandColors.cardHigh,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BrandColors.orange.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  s.t('jobRunning'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              Text(
                '${machine.jobAcked}/${machine.jobTotal}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: BrandColors.muted,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: machine.jobProgress,
            minHeight: 5,
            borderRadius: BorderRadius.circular(6),
            backgroundColor: BrandColors.border,
          ),
          const SizedBox(height: 9),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: machine.cancelJob,
              icon: const Icon(Icons.stop_circle_outlined, size: 17),
              label: Text(s.t('cancelJob')),
            ),
          ),
        ],
      ),
    );
  }
}
