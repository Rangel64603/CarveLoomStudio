import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../l10n/app_strings.dart';
import '../../models/job_models.dart';
import '../../services/design_controller.dart';
import '../../services/file_service.dart';
import '../../services/machine_controller.dart';
import '../theme/carveloom_theme.dart';
import '../utils/job_runner.dart';
import '../widgets/common.dart';
import '../widgets/relief_preview.dart';

class ReliefScreen extends StatelessWidget {
  const ReliefScreen({super.key, this.onGoToDesign});

  final VoidCallback? onGoToDesign;

  @override
  Widget build(BuildContext context) {
    final design = context.watch<DesignController>();
    final app = context.watch<AppController>();
    final machine = context.watch<MachineController>();
    final controls = _controls(context, design, app, machine);
    final preview = design.processed == null
        ? _NoRelief(onGoToDesign: onGoToDesign)
        : ReliefPreview(
            design: design.processed!,
            settings: design.reliefSettings,
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(),
                const SizedBox(height: 12),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 404,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: controls,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          children: [
                            const JobProgressCard(),
                            Expanded(child: preview),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(),
              const SizedBox(height: 10),
              const JobProgressCard(),
              SizedBox(
                height: constraints.maxWidth < 380 ? 300 : 360,
                child: preview,
              ),
              const SizedBox(height: 14),
              controls,
            ],
          ),
        );
      },
    );
  }

  Widget _controls(
    BuildContext context,
    DesignController design,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final relief = design.reliefSettings;
    final hasImage = design.processed != null;
    final busy = machine.jobActive;
    final profile = app.profile;
    final belowZero =
        profile.originZ - (relief.layers - 1) * relief.zStepMm < 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          title: s.t('reliefOptions'),
          icon: Icons.layers_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NumberField(
                label: s.t('reliefDepth'),
                value: relief.depthMm,
                decimals: 2,
                min: 0.1,
                max: 20,
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(depthMm: value),
                ),
              ),
              const SizedBox(height: 8),
              LabeledSlider(
                label: s.t('reliefLayers'),
                value: relief.layers.toDouble(),
                min: 2,
                max: 12,
                divisions: 10,
                valueText: '${relief.layers}',
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(layers: value.round()),
                ),
              ),
              NumberField(
                label: s.t('reliefZStep'),
                value: relief.zStepMm,
                decimals: 2,
                min: 0.02,
                max: 2,
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(zStepMm: value),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.t(
                  'reliefLayerDepth',
                  args: {'depth': relief.layerCutDepthMm.toStringAsFixed(2)},
                ),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: BrandColors.orangeBright,
                    ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(s.t('reliefCumulative')),
                value: relief.cumulative,
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(cumulative: value),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(s.t('reliefLayerZ')),
                value: relief.layerZ,
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(layerZ: value),
                ),
              ),
              if (relief.layerZ) ...[
                const SizedBox(height: 2),
                Text(
                  s.t('reliefLayerZHint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.muted,
                        height: 1.4,
                      ),
                ),
                if (belowZero) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: BrandColors.danger.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: BrandColors.danger.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Text(
                      s.t('reliefZWarning'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
        SectionCard(
          title: s.t('reliefPreview'),
          icon: Icons.view_in_ar_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledSlider(
                label: s.t('reliefYaw'),
                value: relief.yawDeg,
                min: -180,
                max: 180,
                divisions: 360,
                valueText: '${relief.yawDeg.toStringAsFixed(0)}°',
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(yawDeg: value),
                ),
              ),
              LabeledSlider(
                label: s.t('reliefPitch'),
                value: relief.pitchDeg,
                min: 15,
                max: 85,
                divisions: 70,
                valueText: '${relief.pitchDeg.toStringAsFixed(0)}°',
                onChanged: (value) => design.updateReliefSettings(
                  relief.copyWith(pitchDeg: value),
                ),
              ),
              Text(
                s.t('reliefHint'),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: BrandColors.muted,
                      height: 1.4,
                    ),
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('reliefOutput'),
          icon: Icons.output_outlined,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: hasImage && !busy
                    ? () => _sendJob(context, design, machine, app)
                    : null,
                icon: const Icon(Icons.play_arrow_rounded, size: 19),
                label: Text(
                  s.t(relief.layerZ ? 'send3dJob' : 'sendJob'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: hasImage && !busy
                    ? () => _exportGcode(context, design, app)
                    : null,
                icon: const Icon(Icons.save_alt_rounded, size: 17),
                label: Text(s.t('exportGcode')),
              ),
              OutlinedButton.icon(
                onPressed: hasImage ? () => _exportStl(context, design) : null,
                icon: const Icon(Icons.view_in_ar_outlined, size: 17),
                label: Text(s.t('exportStl')),
              ),
              OutlinedButton.icon(
                onPressed: hasImage
                    ? () => _exportHeightmap(context, design)
                    : null,
                icon: const Icon(Icons.terrain_outlined, size: 17),
                label: Text(s.t('exportHeightmap')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _sendJob(
    BuildContext context,
    DesignController design,
    MachineController machine,
    AppController app,
  ) async {
    final s = context.s;
    if (!machine.isConnected) {
      _snack(context, s.t('connectFirst'));
      return;
    }
    final GcodeJob job;
    try {
      job = design.buildJob(app.profile, relief: true);
    } catch (_) {
      _snack(context, s.t('noImageMessage'));
      return;
    }
    await confirmAndSendJob(context, machine: machine, job: job);
  }

  Future<void> _exportGcode(
    BuildContext context,
    DesignController design,
    AppController app,
  ) async {
    try {
      final job = design.buildJob(app.profile, relief: true);
      await exportGcodeFile(context, job);
    } catch (_) {
      _snack(context, context.s.t('noImageMessage'));
    }
  }

  Future<void> _exportStl(
    BuildContext context,
    DesignController design,
  ) async {
    final s = context.s;
    try {
      final bytes = design.buildStl();
      final saved = await const FileService().saveBytes(
        fileName: 'carveloom-studio.stl',
        bytes: bytes,
        mimeType: 'model/stl',
        dialogTitle: s.t('exportStl'),
      );
      _snack(context, saved ? s.t('stlExported') : s.t('saveFailed'));
    } catch (_) {
      _snack(context, s.t('saveFailed'));
    }
  }

  Future<void> _exportHeightmap(
    BuildContext context,
    DesignController design,
  ) async {
    final s = context.s;
    final bytes = design.heightmapPng();
    if (bytes == null) return;
    try {
      final saved = await const FileService().saveBytes(
        fileName: 'carveloom-studio-heightmap.png',
        bytes: Uint8List.fromList(bytes),
        mimeType: 'image/png',
        dialogTitle: s.t('exportHeightmap'),
      );
      _snack(context, saved ? s.t('heightmapExported') : s.t('saveFailed'));
    } catch (_) {
      _snack(context, s.t('saveFailed'));
    }
  }

  void _snack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.t('reliefTitle'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 3),
        Text(
          s.t('reliefSubtitle'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: BrandColors.muted,
              ),
        ),
      ],
    );
  }
}

class _NoRelief extends StatelessWidget {
  const _NoRelief({this.onGoToDesign});

  final VoidCallback? onGoToDesign;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      decoration: BoxDecoration(
        color: BrandColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BrandColors.border),
      ),
      child: EmptyState(
        icon: Icons.view_in_ar_rounded,
        title: s.t('noArtworkTitle'),
        body: s.t('reliefNoImage'),
        action: onGoToDesign == null
            ? null
            : FilledButton.tonalIcon(
                onPressed: onGoToDesign,
                icon: const Icon(Icons.image_outlined, size: 17),
                label: Text(s.t('navDesign')),
              ),
      ),
    );
  }
}
