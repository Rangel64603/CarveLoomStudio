import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_controller.dart';
import '../../l10n/app_strings.dart';
import '../../models/design_settings.dart';
import '../../models/job_models.dart';
import '../../models/machine_profile.dart';
import '../../services/design_controller.dart';
import '../../services/file_service.dart';
import '../../services/machine_controller.dart';
import '../theme/carveloom_theme.dart';
import '../widgets/bed_preview.dart';
import '../widgets/common.dart';

class DesignScreen extends StatefulWidget {
  const DesignScreen({super.key});

  @override
  State<DesignScreen> createState() => _DesignScreenState();
}

class _DesignScreenState extends State<DesignScreen> {
  final TextEditingController _textController = TextEditingController();
  final FileService _files = const FileService();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final design = context.watch<DesignController>();
    final app = context.watch<AppController>();
    final machine = context.watch<MachineController>();
    final controls = _buildControls(context, design, app, machine);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 980;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Header(design: design),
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
                            const Expanded(child: BedPreview()),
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
              _Header(design: design),
              const SizedBox(height: 10),
              const JobProgressCard(),
              SizedBox(
                height: constraints.maxWidth < 380 ? 260 : 320,
                child: const BedPreview(),
              ),
              const SizedBox(height: 14),
              controls,
            ],
          ),
        );
      },
    );
  }

  Widget _buildControls(
    BuildContext context,
    DesignController design,
    AppController app,
    MachineController machine,
  ) {
    final s = context.s;
    final settings = design.settings;
    final hasImage = design.processed != null;
    final profile = app.profile;
    final outside = profile.originX + settings.widthMm >
            profile.bedWidthMm + 0.01 ||
        profile.originY + settings.heightMm > profile.bedHeightMm + 0.01;
    final busy = machine.jobActive;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          title: s.t('artwork'),
          icon: Icons.image_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                    label: Text(s.t('importImage')),
                  ),
                  OutlinedButton.icon(
                    onPressed: _loadDemo,
                    icon: const Icon(Icons.auto_awesome_outlined, size: 17),
                    label: Text(s.t('loadDemo')),
                  ),
                  OutlinedButton.icon(
                    onPressed: hasImage ? design.clearDesign : null,
                    icon: const Icon(Icons.close_rounded, size: 17),
                    label: Text(s.t('clearArtwork')),
                  ),
                ],
              ),
              if (design.sourceName != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.insert_drive_file_outlined,
                      size: 15,
                      color: BrandColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        design.sourceName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: BrandColors.muted,
                            ),
                      ),
                    ),
                    Text(
                      s.t('designStats', args: {
                        'width': settings.widthMm.toStringAsFixed(1),
                        'height': settings.heightMm.toStringAsFixed(1),
                      }),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: BrandColors.orangeBright,
                          ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        SectionCard(
          title: s.t('imageSettings'),
          icon: Icons.tune_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: NumberField(
                      label: s.t('widthMm'),
                      value: settings.widthMm,
                      decimals: 1,
                      min: 5,
                      max: 2000,
                      enabled: hasImage,
                      onChanged: design.setWidth,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NumberField(
                      label: s.t('heightMm'),
                      value: settings.heightMm,
                      decimals: 1,
                      min: 5,
                      max: 2000,
                      enabled: hasImage,
                      onChanged: design.setHeight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Tooltip(
                    message: s.t('lockAspect'),
                    child: IconButton(
                      onPressed: hasImage
                          ? () => design.setLockAspect(!settings.lockAspect)
                          : null,
                      icon: Icon(
                        settings.lockAspect
                            ? Icons.lock_rounded
                            : Icons.lock_open_rounded,
                        size: 19,
                        color: settings.lockAspect
                            ? BrandColors.orange
                            : BrandColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: hasImage
                              ? () => design.fitBed(
                                    bedWidthMm: profile.bedWidthMm,
                                    bedHeightMm: profile.bedHeightMm,
                                    originX: profile.originX,
                                    originY: profile.originY,
                                  )
                              : null,
                          icon: const Icon(Icons.fit_screen_rounded, size: 17),
                          label: Text(s.t('fitBed')),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (outside) ...[
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: BrandColors.danger.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: BrandColors.danger.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.report_problem_outlined,
                        size: 16,
                        color: BrandColors.danger,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t('workAreaExceeded'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              LabeledSlider(
                label: s.t('rotation'),
                value: settings.rotationDeg,
                min: -180,
                max: 180,
                divisions: 360,
                valueText: '${settings.rotationDeg.toStringAsFixed(0)}°',
                enabled: hasImage,
                onChanged: (value) => design.updateSettings(
                  settings.copyWith(rotationDeg: value),
                ),
              ),
              LabeledSlider(
                label: s.t('contrast'),
                value: settings.contrast,
                min: -100,
                max: 100,
                divisions: 40,
                enabled: hasImage,
                onChanged: (value) => design.updateSettings(
                  settings.copyWith(contrast: value),
                ),
              ),
              LabeledSlider(
                label: s.t('brightness'),
                value: settings.brightness,
                min: -100,
                max: 100,
                divisions: 40,
                enabled: hasImage,
                onChanged: (value) => design.updateSettings(
                  settings.copyWith(brightness: value),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(s.t('invert')),
                value: settings.invert,
                onChanged: hasImage
                    ? (value) => design.updateSettings(
                          settings.copyWith(invert: value),
                        )
                    : null,
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('textTool'),
          icon: Icons.text_fields_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('textInput'),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: BrandColors.muted,
                    ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _textController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: s.t('textInputHint'),
                  hintMaxLines: 2,
                ),
                onChanged: (value) => design.updateTextSettings(
                  design.textSettings.copyWith(text: value),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton.icon(
                    onPressed: _importTextFile,
                    icon: const Icon(Icons.file_open_outlined, size: 16),
                    label: Text(s.t('importTextFile')),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              LabeledSlider(
                label: s.t('textSize'),
                value: design.textSettings.fontSize,
                min: 24,
                max: 220,
                divisions: 196,
                onChanged: (value) => design.updateTextSettings(
                  design.textSettings.copyWith(fontSize: value),
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text(s.t('alignLeft')),
                    selected:
                        design.textSettings.alignment == TextAlignment.left,
                    onSelected: (_) => design.updateTextSettings(
                      design.textSettings
                          .copyWith(alignment: TextAlignment.left),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(s.t('alignCenter')),
                    selected:
                        design.textSettings.alignment == TextAlignment.center,
                    onSelected: (_) => design.updateTextSettings(
                      design.textSettings
                          .copyWith(alignment: TextAlignment.center),
                    ),
                  ),
                  ChoiceChip(
                    label: Text(s.t('alignRight')),
                    selected:
                        design.textSettings.alignment == TextAlignment.right,
                    onSelected: (_) => design.updateTextSettings(
                      design.textSettings
                          .copyWith(alignment: TextAlignment.right),
                    ),
                  ),
                  FilterChip(
                    label: Text(s.t('bold')),
                    selected: design.textSettings.bold,
                    onSelected: (value) => design.updateTextSettings(
                      design.textSettings.copyWith(bold: value),
                    ),
                  ),
                  FilterChip(
                    label: Text(s.t('italic')),
                    selected: design.textSettings.italic,
                    onSelected: (value) => design.updateTextSettings(
                      design.textSettings.copyWith(italic: value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: _createText,
                icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                label: Text(s.t('createText')),
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('engraving'),
          icon: Icons.local_fire_department_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InputDecorator(
                decoration: InputDecoration(labelText: s.t('mode')),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<RasterMode>(
                    value: settings.mode,
                    isDense: true,
                    isExpanded: true,
                    dropdownColor: BrandColors.cardHigh,
                    items: RasterMode.values
                        .map(
                          (mode) => DropdownMenuItem<RasterMode>(
                            value: mode,
                            child: Text(
                              switch (mode) {
                                RasterMode.dither => s.t('modeDither'),
                                RasterMode.grayscale => s.t('modeGrayscale'),
                                RasterMode.threshold => s.t('modeThreshold'),
                              },
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      design.updateSettings(settings.copyWith(mode: value));
                    },
                  ),
                ),
              ),
              if (settings.mode != RasterMode.grayscale)
                LabeledSlider(
                  label: s.t('threshold'),
                  value: settings.threshold.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  valueText: '${settings.threshold}%',
                  onChanged: (value) => design.updateSettings(
                    settings.copyWith(threshold: value.round()),
                  ),
                ),
              LabeledSlider(
                label: s.t('powerPercent'),
                value: settings.powerPercent.toDouble(),
                min: 1,
                max: 100,
                divisions: 99,
                valueText: '${settings.powerPercent}%',
                onChanged: (value) => design.updateSettings(
                  settings.copyWith(powerPercent: value.round()),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: NumberField(
                      label: s.t('feedRate'),
                      value: settings.feedRate.toDouble(),
                      decimals: 0,
                      min: 100,
                      max: 8000,
                      onChanged: (value) => design.updateSettings(
                        settings.copyWith(feedRate: value.round()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NumberField(
                      label: s.t('lineInterval'),
                      value: settings.lineInterval,
                      decimals: 2,
                      min: 0.02,
                      max: 2,
                      onChanged: (value) => design.updateSettings(
                        settings.copyWith(lineInterval: value),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LabeledSlider(
                label: s.t('detailPx'),
                value: settings.detailPx.toDouble(),
                min: 200,
                max: 900,
                divisions: 14,
                valueText: '${settings.detailPx}',
                onChanged: (value) => design.updateSettings(
                  settings.copyWith(detailPx: value.round()),
                ),
              ),
              if (settings.mode != RasterMode.grayscale)
                Text(
                  s.t('thresholdHint'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: BrandColors.muted,
                        fontSize: 11,
                      ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: hasImage && !busy
                        ? () => _sendJob(design, app, machine, false)
                        : null,
                    icon: const Icon(Icons.play_arrow_rounded, size: 19),
                    label: Text(s.t('sendJob')),
                  ),
                  OutlinedButton.icon(
                    onPressed: hasImage && !busy
                        ? () => _exportGcode(design, profile)
                        : null,
                    icon: const Icon(Icons.save_alt_rounded, size: 17),
                    label: Text(s.t('exportGcode')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickImage() async {
    final pick = await _files.pickImage();
    if (pick == null || !mounted) return;
    await _loadImage(pick.bytes, pick.name);
  }

  Future<bool> _loadImage(Uint8List bytes, String name) async {
    final design = context.read<DesignController>();
    final bed = context.read<AppController>().profile.bedWidthMm;
    try {
      await design.loadImage(bytes, name, bedWidthMm: bed);
      return true;
    } catch (error) {
      if (!mounted) return false;
      _snack(context.s.t('importFailed'));
      return false;
    }
  }

  Future<void> _loadDemo() async {
    try {
      final data = await rootBundle.load('assets/sample/demo.png');
      final ok = await _loadImage(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        'demo.png',
      );
      if (ok && mounted) _snack(context.s.t('demoLoaded'));
    } catch (_) {
      if (mounted) _snack(context.s.t('importFailed'));
    }
  }

  Future<void> _importTextFile() async {
    final pick = await _files.pickTextFile();
    if (pick == null || !mounted) return;
    final design = context.read<DesignController>();
    _textController.text = pick.text;
    design.updateTextSettings(design.textSettings.copyWith(text: pick.text));
    _snack(context.s.t('textFileImported'));
  }

  Future<void> _createText() async {
    final s = context.s;
    final design = context.read<DesignController>();
    if (_textController.text.trim().isEmpty) {
      _snack(s.t('textEmptyError'));
      return;
    }
    if (_textController.text != design.textSettings.text) {
      design.updateTextSettings(
        design.textSettings.copyWith(text: _textController.text),
      );
    }
    try {
      await design.createTextDesign(
        bedWidthMm: context.read<AppController>().profile.bedWidthMm,
      );
    } catch (_) {
      if (mounted) _snack(s.t('textEmptyError'));
    }
  }

  Future<void> _sendJob(
    DesignController design,
    AppController app,
    MachineController machine,
    bool relief,
  ) async {
    final s = context.s;
    if (!machine.isConnected) {
      _snack(s.t('connectFirst'));
      return;
    }
    final GcodeJob job;
    try {
      job = design.buildJob(app.profile, relief: relief);
    } catch (_) {
      _snack(s.t('noImageMessage'));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final s = context.s;
        return AlertDialog(
          title: Text(s.t('jobConfirmTitle')),
          content: Text(s.t('jobConfirmBody')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(s.t('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(s.t('startJob')),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    try {
      final future = machine.sendJob(job);
      _snack(s.t('jobStarted'));
      await future;
      if (mounted) _snack(s.t('jobFinished'));
    } on JobCanceled {
      if (mounted) _snack(s.t('jobCanceled'));
    } catch (error) {
      if (mounted) {
        _snack('${s.t('jobFailed')}: ${_shortError(error)}');
      }
    }
  }

  Future<void> _exportGcode(
    DesignController design,
    MachineProfile profile,
  ) async {
    final s = context.s;
    try {
      final job = design.buildJob(profile);
      final saved = await _files.saveBytes(
        fileName: 'carveloom-studio.gcode',
        bytes: Uint8List.fromList(utf8.encode(job.text)),
        mimeType: 'text/x-gcode',
        dialogTitle: s.t('exportGcode'),
      );
      if (!mounted) return;
      _snack(saved ? s.t('exportSaved') : s.t('saveFailed'));
    } catch (_) {
      if (mounted) _snack(s.t('saveFailed'));
    }
  }

  String _shortError(Object error) {
    final text = error.toString();
    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.design});

  final DesignController design;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Row(
      children: [
        Expanded(
          child: Text(
            s.t('designTitle'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (design.processed != null)
          StatusPill(
            label: '${design.settings.detailPx} px',
            color: BrandColors.cyan,
            icon: Icons.grid_on_rounded,
          ),
      ],
    );
  }
}
