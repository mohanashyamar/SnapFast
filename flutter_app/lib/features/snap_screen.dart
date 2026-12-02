import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/food_api.dart';
import '../data/vision_client.dart';
import '../domain/fasting.dart';
import '../domain/meal_jpeg.dart';
import '../domain/photo_quality.dart';
import '../domain/vision.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/meal_editor.dart';
import 'persist.dart';

class SnapScreen extends ConsumerStatefulWidget {
  const SnapScreen({super.key, this.client, this.foods});

  final VisionClient? client;
  final OpenFoodFacts? foods;

  @override
  ConsumerState<SnapScreen> createState() => _SnapScreenState();
}

class _SnapScreenState extends ConsumerState<SnapScreen> {
  CameraController? _camera;
  var _tab = 0;
  var _busy = false;
  Uint8List? _held;
  Set<PhotoIssue> _issues = {};
  String? _message;
  final _hint = TextEditingController();

  @override
  void initState() {
    super.initState();
    _openCamera();
  }

  Future<void> _openCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty || !mounted) return;
      final controller = CameraController(cameras.first, ResolutionPreset.medium, enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } catch (e) {
      if (mounted) setState(() => _message = 'Camera unavailable. You can still pick a photo.');
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    _hint.dispose();
    super.dispose();
  }

  Future<void> _take() async {
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    final file = await camera.takePicture();
    await _prepare(await file.readAsBytes());
  }

  Future<void> _gallery() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    await _prepare(await picked.readAsBytes());
  }

  Future<void> _prepare(Uint8List raw) async {
    setState(() => _busy = true);
    try {
      final jpeg = MealJpeg.encode(raw);
      final sample = MealJpeg.luminance(jpeg);
      final issues = PhotoQuality.assess(sample.$1, sample.$2, sample.$3);
      if (!mounted) return;
      setState(() {
        _held = jpeg;
        _issues = issues;
        _busy = false;
      });
      if (issues.isEmpty) await _analyze(jpeg);
    } catch (e) {
      if (mounted) setState(() { _busy = false; _message = 'Could not read that photo.'; });
    }
  }

  Future<void> _analyze(Uint8List jpeg) async {
    final settings = ref.read(settingsProvider);
    final used = settings.scansUsedOn(DateTime.now());
    if (!ScanAccounting.canSpend(premium: settings.premium, usedToday: used)) {
      setState(() => _message = 'Free scans are used for today.');
      return;
    }
    if (!settings.visionConsent) {
      setState(() => _message = 'Allow meal analysis in Me before snapping.');
      return;
    }
    setState(() { _busy = true; _issues = {}; _held = null; });
    final cuisine = ref.read(cuisineProvider).value;
    final client = widget.client ?? VisionClient();
    final estimate = await client.analyzeJpeg(jpeg, hint: _hint.text, dishes: cuisine);
    await ref.read(settingsProvider.notifier).noteScan(estimate, DateTime.now());
    if (!mounted) return;
    setState(() => _busy = false);
    await _show(estimate);
  }

  Future<void> _barcode(String code) async {
    setState(() => _busy = true);
    try {
      final food = await (widget.foods ?? OpenFoodFacts()).byBarcode(code);
      if (!mounted) return;
      setState(() => _busy = false);
      if (food == null) {
        setState(() => _message = 'No product for that barcode.');
        return;
      }
      await _show(MealEstimate(items: [food.item()], confidence: 0.9, source: 'off', fatAnswered: false));
    } catch (e) {
      if (mounted) setState(() { _busy = false; _message = 'Barcode lookup failed.'; });
    }
  }

  Future<void> _show(MealEstimate estimate) async {
    await showFSheet<void>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.92,
      builder: (context) => MealEditor(
        draft: MealDraft(estimate: estimate),
        gentle: ref.read(settingsProvider).gentle,
        onSave: (saved) async {
          final settings = ref.read(settingsProvider);
          final status = FastingEngine.status(settings.fasting);
          final db = ref.read(dbProvider);
          await db.insertMeal(mealCompanion(
            saved,
            timestamp: DateTime.now().millisecondsSinceEpoch,
            withinWindow: status.inEatingWindow || status.fastingOff,
          ));
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        title: const Text('Snap'),
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft), onPress: () => context.pop())],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                FButton(variant: _tab == 0 ? .primary : .outline, onPress: () => setState(() => _tab = 0), child: const Text('Photo')),
                const SizedBox(width: 8),
                FButton(variant: _tab == 1 ? .primary : .outline, onPress: () => setState(() => _tab = 1), child: const Text('Barcode')),
              ],
            ),
          ),
          if (_message != null) Padding(padding: const EdgeInsets.all(12), child: Text(_message!, style: const TextStyle(color: SnapTokens.error))),
          Expanded(child: _tab == 0 ? _photo(camera) : _scanner()),
        ],
      ),
    );
  }

  Widget _photo(CameraController? camera) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (camera != null && camera.value.isInitialized) CameraPreview(camera) else const ColoredBox(color: SnapTokens.canvas),
        const IgnorePointer(child: Center(child: _Frame())),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Column(
            children: [
              FTextField(control: .managed(controller: _hint), label: const Text('Dish hint, optional')),
              const SizedBox(height: 8),
              if (_issues.isNotEmpty && _held != null)
                FCard(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Text('Photo looks ${_issues.map((e) => e.name).join(', ')}.', style: const TextStyle(color: SnapTokens.fat)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            FButton(variant: .outline, onPress: () => setState(() { _held = null; _issues = {}; }), child: const Text('Retake')),
                            const SizedBox(width: 8),
                            FButton(onPress: _busy ? null : () => _analyze(_held!), child: const Text('Analyze anyway')),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    FButton(variant: .outline, onPress: _busy ? null : _gallery, child: const Text('Gallery')),
                    const SizedBox(width: 8),
                    FButton(onPress: _busy ? null : _take, child: Text(_busy ? 'Working' : 'Snap')),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _scanner() {
    return MobileScanner(
      onDetect: (capture) {
        final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
        if (raw == null || _busy) return;
        _barcode(raw);
      },
    );
  }
}

class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      height: 260,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xCCF2F5F7)),
        borderRadius: BorderRadius.circular(24),
      ),
    );
  }
}
