import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';
import '../../models/job_models.dart';
import '../../services/file_service.dart';
import '../../services/machine_controller.dart';

Future<void> confirmAndSendJob(
  BuildContext context, {
  required MachineController machine,
  required GcodeJob job,
}) async {
  final s = context.s;
  if (!machine.isConnected) {
    _snack(context, s.t('connectFirst'));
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
  if (confirmed != true || !context.mounted) return;
  try {
    final future = machine.sendJob(job);
    _snack(context, s.t('jobStarted'));
    await future;
    if (context.mounted) _snack(context, s.t('jobFinished'));
  } on JobCanceled {
    if (context.mounted) _snack(context, s.t('jobCanceled'));
  } catch (error) {
    if (context.mounted) {
      _snack(context, '${s.t('jobFailed')}: ${_shortError(error)}');
    }
  }
}

Future<void> exportGcodeFile(
  BuildContext context,
  GcodeJob job, {
  String fileName = 'carveloom-studio.gcode',
}) async {
  final s = context.s;
  final saved = await const FileService().saveBytes(
    fileName: fileName,
    bytes: Uint8List.fromList(utf8.encode(job.text)),
    mimeType: 'text/x-gcode',
    dialogTitle: s.t('exportGcode'),
  );
  if (context.mounted) {
    _snack(context, saved ? s.t('exportSaved') : s.t('saveFailed'));
  }
}

void _snack(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String _shortError(Object error) {
  final text = error.toString();
  return text.length > 120 ? '${text.substring(0, 120)}…' : text;
}
