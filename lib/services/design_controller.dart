import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../models/design_settings.dart';
import '../models/job_models.dart';
import '../models/machine_profile.dart';
import 'gcode_generator.dart';
import 'image_pipeline.dart';
import 'stl_exporter.dart';
import 'text_rasterizer.dart';

class DesignController extends ChangeNotifier {
  DesignController({
    ImagePipeline? imagePipeline,
    TextRasterizer? textRasterizer,
    GcodeGenerator? gcodeGenerator,
    StlExporter? stlExporter,
  })  : _imagePipeline = imagePipeline ?? const ImagePipeline(),
        _textRasterizer = textRasterizer ?? const TextRasterizer(),
        _gcodeGenerator = gcodeGenerator ?? const GcodeGenerator(),
        _stlExporter = stlExporter ?? const StlExporter();

  final ImagePipeline _imagePipeline;
  final TextRasterizer _textRasterizer;
  final GcodeGenerator _gcodeGenerator;
  final StlExporter _stlExporter;

  DesignSettings _settings = const DesignSettings();
  TextJobSettings _textSettings = const TextJobSettings();
  ReliefSettings _reliefSettings = const ReliefSettings();
  Uint8List? _sourceBytes;
  String? _sourceName;
  double _sourceAspect = 1;
  ProcessedDesign? _processed;
  bool _processing = false;
  String? _error;
  Timer? _processDebounce;
  int _processToken = 0;

  DesignSettings get settings => _settings;
  TextJobSettings get textSettings => _textSettings;
  ReliefSettings get reliefSettings => _reliefSettings;
  Uint8List? get sourceBytes => _sourceBytes;
  String? get sourceName => _sourceName;
  ProcessedDesign? get processed => _processed;
  bool get hasImage => _sourceBytes != null && _processed != null;
  bool get isProcessing => _processing;
  String? get error => _error;
  double get sourceAspect => _sourceAspect;

  Future<void> loadImage(
    Uint8List bytes,
    String name, {
    required double bedWidthMm,
    double? preferredWidthMm,
  }) async {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const ImageImportException('The file is not a supported image');
    }
    final first = img.bakeOrientation(img.Image.from(decoded.frames.first));
    final aspect = first.width / first.height;
    final width = (preferredWidthMm ??
            math.min(100.0, math.max(20.0, bedWidthMm * 0.65)))
        .clamp(5.0, math.max(5.0, bedWidthMm * 2))
        .toDouble();
    _sourceAspect = aspect;
    _sourceBytes = bytes;
    _sourceName = name;
    _settings = _settings.copyWith(
      widthMm: width,
      heightMm: width / aspect,
      lockAspect: true,
      rotationDeg: 0,
      contrast: 0,
      brightness: 0,
      invert: false,
    );
    _error = null;
    _processNow();
    notifyListeners();
  }

  Future<void> createTextDesign({required double bedWidthMm}) async {
    final bytes = await _textRasterizer.rasterize(_textSettings);
    final width =
        math.min(100.0, math.max(20.0, bedWidthMm * 0.65)).toDouble();
    await loadImage(
      bytes,
      'Text',
      bedWidthMm: bedWidthMm,
      preferredWidthMm: width,
    );
    _sourceName = 'Text';
    notifyListeners();
  }

  void clearDesign() {
    _processDebounce?.cancel();
    _sourceBytes = null;
    _sourceName = null;
    _processed = null;
    _error = null;
    _processing = false;
    notifyListeners();
  }

  void setWidth(double value) {
    if (value <= 0) return;
    final next = _settings.copyWith(widthMm: value);
    _updateSettings(
      _settings.lockAspect
          ? next.copyWith(heightMm: value / _sourceAspect)
          : next,
    );
  }

  void setHeight(double value) {
    if (value <= 0) return;
    final next = _settings.copyWith(heightMm: value);
    _updateSettings(
      _settings.lockAspect
          ? next.copyWith(widthMm: value * _sourceAspect)
          : next,
    );
  }

  void setLockAspect(bool value) {
    var next = _settings.copyWith(lockAspect: value);
    if (value) {
      next = next.copyWith(heightMm: next.widthMm / _sourceAspect);
    }
    _updateSettings(next);
  }

  void fitBed({
    required double bedWidthMm,
    required double bedHeightMm,
    required double originX,
    required double originY,
  }) {
    final availableW = math.max(5.0, (bedWidthMm - originX) * 0.92);
    final availableH = math.max(5.0, (bedHeightMm - originY) * 0.92);
    double w;
    double h;
    if (_sourceAspect >= availableW / availableH) {
      w = availableW;
      h = w / _sourceAspect;
    } else {
      h = availableH;
      w = h * _sourceAspect;
    }
    _updateSettings(_settings.copyWith(widthMm: w, heightMm: h));
  }

  void updateSettings(DesignSettings settings) => _updateSettings(settings);

  void updateTextSettings(TextJobSettings settings) {
    _textSettings = settings;
    notifyListeners();
  }

  void updateReliefSettings(ReliefSettings settings) {
    _reliefSettings = settings;
    notifyListeners();
  }

  void _updateSettings(DesignSettings settings) {
    _settings = settings;
    _scheduleProcess();
    notifyListeners();
  }

  void _scheduleProcess() {
    _processDebounce?.cancel();
    _processDebounce = Timer(const Duration(milliseconds: 70), _processNow);
  }

  void _processNow() {
    if (_sourceBytes == null) {
      _processed = null;
      _processing = false;
      return;
    }
    final token = ++_processToken;
    _processing = true;
    try {
      final result = _imagePipeline.process(
        sourceBytes: _sourceBytes!,
        settings: _settings,
      );
      if (token != _processToken) return;
      _processed = result;
      _error = null;
    } catch (error) {
      if (token != _processToken) return;
      _error = error.toString();
    } finally {
      if (token == _processToken) _processing = false;
    }
    notifyListeners();
  }

  GcodeJob buildJob(MachineProfile profile, {bool relief = false}) {
    final design = _processed;
    if (design == null) {
      throw const GcodeGenerationException('Import an image or create text first');
    }
    return _gcodeGenerator.generate(
      design: design,
      settings: _settings,
      profile: profile,
      relief: _reliefSettings,
      layeredRelief: relief && _reliefSettings.layerZ,
    );
  }

  Uint8List buildStl() {
    final design = _processed;
    if (design == null) {
      throw const GcodeGenerationException('Import an image or create text first');
    }
    return _stlExporter.generate(
      design: design,
      widthMm: _settings.widthMm,
      heightMm: _settings.heightMm,
      depthMm: _reliefSettings.depthMm,
    );
  }

  Uint8List? heightmapPng() => _processed?.pngBytes;

  @override
  void dispose() {
    _processDebounce?.cancel();
    super.dispose();
  }
}
