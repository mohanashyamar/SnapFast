import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../debug_log.dart';
import '../data/food_api.dart';
import '../data/vision_client.dart';
import '../domain/cuisine.dart';
import '../domain/observance_calendar.dart';
import '../domain/described_meal.dart';
import '../domain/fasting.dart';
import '../domain/label_food.dart';
import '../domain/camera_gate.dart';
import '../domain/meal_jpeg.dart';
import '../domain/photo_quality.dart';
import '../domain/surface_copy.dart';
import '../domain/vision.dart';
import '../platform/haptics.dart';
import '../platform/speech_capture.dart';
import '../state/providers.dart';
import '../widgets/check_in_banner.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/ai_consent.dart';
import '../widgets/chrome.dart';
import '../widgets/snap_scene.dart';
import '../widgets/describe_meal_card.dart';
import '../widgets/label_food_sheet.dart';
import '../widgets/meal_editor.dart';
import 'persist.dart';
import 'quick_actions.dart';
import 'snap_enhancements.dart';

part 'snap_chrome.dart';

class SnapScreen extends ConsumerStatefulWidget {
  const SnapScreen({super.key, this.client, this.foods, this.initialMessage, this.initialJpeg});

  final VisionClient? client;
  final OpenFoodFacts? foods;
  final String? initialMessage;

  /// Starts analysis without the camera. Used when a photo is already in hand.
  final Uint8List? initialJpeg;

  @override
  ConsumerState<SnapScreen> createState() => _SnapScreenState();
}

class _SnapScreenState extends ConsumerState<SnapScreen> {
  CameraController? _camera;
  var _torch = false;
  var _tab = 0;
  var _busy = false;
  var _hintOpen = false;
  Uint8List? _held;
  Uint8List? _lastJpeg;
  Set<PhotoIssue> _issues = {};
  String? _message;
  String? _lastBarcode;
  final _hint = TextEditingController();
  final _query = TextEditingController();
  final _describe = TextEditingController();
  var _labelNext = false;
  List<PackagedFood> _hits = const [];
  List<Dish> _dishes = const [];

  @override
  void initState() {
    super.initState();
    _message = widget.initialMessage;
    final jpeg = widget.initialJpeg;
    if (jpeg != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_analyze(jpeg));
      });
    } else if (widget.initialMessage == null) {
      _openCamera();
    }
  }

  Future<void> _openCamera() async {
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) {
        setState(() => _message = CameraGate.missingMessage);
        return;
      }
      final controller = CameraController(cameras.first, ResolutionPreset.medium, enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _camera = controller);
    } catch (error) {
      debugNote('camera', error);
      if (mounted) setState(() => _message = CameraGate.message(CameraGate.classify(error, hadCamera: false, camerasFound: _camera != null)));
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    _hint.dispose();
    _query.dispose();
    _describe.dispose();
    unawaited(SpeechCapture.stop());
    super.dispose();
  }

  Future<void> _take() async {
    await HapticsService.play(context, SnapHaptic.light, enabled: ref.read(settingsProvider).haptics);
    if (!mounted) return;
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) {
      if (mounted) setState(() => _message = CameraGate.missingMessage);
      return;
    }
    try {
      final file = await camera.takePicture();
      if (!mounted) return;
      await _prepare(await file.readAsBytes());
    } catch (error) {
      debugNote('camera', error);
      if (!mounted) return;
      final fault = CameraGate.classify(error, hadCamera: true);
      setState(() => _message = CameraGate.message(fault));
      if (fault == CameraFault.revoked) {
        await _camera?.dispose();
        _camera = null;
      }
    }
  }

  Future<void> _gallery() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    await _prepare(await picked.readAsBytes());
  }

  Future<void> _prepare(Uint8List raw) async {
    setState(() => _busy = true);
    try {
      final jpeg = await MealJpeg.encodeAsync(raw);
      if (!mounted) return;
      final sample = await MealJpeg.luminanceAsync(jpeg);
      final issues = PhotoQuality.assess(sample.$1, sample.$2, sample.$3);
      if (!mounted) return;
      setState(() {
        _held = jpeg;
        _issues = issues;
        _busy = false;
      });
      if (issues.isEmpty) {
        if (_labelNext) {
          _labelNext = false;
          await _readLabel(jpeg);
        } else {
          await _analyze(jpeg);
        }
      }
    } catch (error) {
      debugNote('photo prepare', error);
      if (mounted) {
        final tooLarge = error is FormatException && error.message == 'too large';
        setState(() {
          _busy = false;
          _message = tooLarge ? 'That photo is too large to keep. You can try a smaller one.' : 'Could not read that photo.';
        });
      }
    }
  }

  Future<bool> _ensureAiConsent() async {
    if (ref.read(settingsProvider).visionConsent) return true;
    final agreed = await showSnapSheet<bool>(
      context: context,
      title: SurfaceCopy.consentTitle,
      expand: true,
      child: const AiConsentCard(),
    );
    if (agreed == true) {
      await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(visionConsent: true));
      return true;
    }
    if (mounted) setState(() => _message = 'Allow meal analysis in Me before snapping.');
    return false;
  }

  Future<void> _analyze(Uint8List jpeg) async {
    if (!await _ensureAiConsent()) return;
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
    setState(() { _busy = true; _issues = {}; _held = jpeg; _lastJpeg = jpeg; });
    final cuisine = ref.read(cuisineProvider).value;
    final headers = await ref.read(accountProvider).visionHeaders();
    final client = widget.client ?? VisionClient(headers: headers);
    MealEstimate estimate;
    try {
      estimate = await client.analyzeJpeg(jpeg, hint: _hint.text, dishes: cuisine);
    } catch (error) {
      debugNote('analyze', error);
      if (mounted) setState(() { _busy = false; _message = snapLookupNote; });
      return;
    }
    await ref.read(settingsProvider.notifier).noteScan(estimate, DateTime.now());
    if (!mounted) return;
    if (snapHoldPhoto(estimate.status)) {
      setState(() { _busy = false; _message = snapFailureNote(estimate.status); });
      return;
    }
    setState(() { _busy = false; _held = null; });
    await _show(estimate);
  }

  Future<void> _barcode(String code) async {
    _lastBarcode = code;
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
    } catch (error) {
      debugNote('barcode', error);
      if (mounted) setState(() { _busy = false; _message = 'Barcode lookup failed.'; });
    }
  }

  Future<void> _search() async {
    setState(() => _busy = true);
    final dishes = ref.read(cuisineProvider).value?.search(
          _query.text,
          cuisine: ref.read(settingsProvider).cuisineId,
          regions: ref.read(settingsProvider).regions,
          blockedTags: CuisineDb.blockedTags(ref.read(settingsProvider).foodPrefs),
        ) ??
        const <Dish>[];
    try {
      final hits = await (widget.foods ?? OpenFoodFacts()).search(_query.text);
      if (!mounted) return;
      setState(() {
        _dishes = dishes;
        _hits = hits;
        _busy = false;
        _message = hits.isEmpty && dishes.isEmpty ? 'Nothing matched.' : null;
      });
    } catch (error) {
      debugNote('food search', error);
      if (!mounted) return;
      setState(() {
        _dishes = dishes;
        _hits = const [];
        _busy = false;
        _message = dishes.isEmpty ? 'Search failed.' : null;
      });
    }
  }

  void _retry() {
    final message = _message;
    setState(() => _message = null);
    if (message == 'Barcode lookup failed.' && _lastBarcode != null) {
      unawaited(_barcode(_lastBarcode!));
    } else if (message == 'Search failed.') {
      unawaited(_search());
    } else if (message == 'Could not read that photo.') {
      unawaited(_gallery());
    } else if (_lastJpeg != null) {
      unawaited(_analyze(_lastJpeg!));
    }
  }

  Future<void> _manual() async {
    setState(() => _message = null);
    await _show(const MealEstimate(
      items: [MealItem(name: 'Meal', grams: 100, kcal: 0, p: 0, c: 0, f: 0)],
      confidence: 1,
      source: 'manual',
      fatAnswered: true,
    ));
  }

  bool _offersManual(String message) {
    return message == snapOfflineNote ||
        message == snapLookupNote ||
        message == snapQuotaNote ||
        message == 'Barcode lookup failed.' ||
        message == 'Search failed.' ||
        message == 'Could not read that photo.';
  }

  Future<void> _describeMeal() async {
    final text = _describe.text.trim();
    if (text.isEmpty) {
      setState(() => _message = DescribedMeal.emptyNote);
      return;
    }
    if (!await _ensureAiConsent()) return;
    setState(() => _busy = true);
    final settings = ref.read(settingsProvider);
    final cuisine = ref.read(cuisineProvider).value;
    final cuisineId = settings.cuisineId.isEmpty ? null : settings.cuisineId;
    final headers = await ref.read(accountProvider).visionHeaders();
    final client = widget.client ?? VisionClient(headers: headers);
    MealEstimate remote;
    try {
      remote = await client.describe(text, dishes: cuisine, cuisine: cuisineId);
    } catch (error) {
      debugNote('describe', error);
      remote = MealEstimate.problem('failed', 'text');
    }
    final estimate = DescribedMeal.choose(text: text, remote: remote, dishes: cuisine, cuisine: cuisineId);
    if (!mounted) return;
    setState(() => _busy = false);
    await _show(estimate, note: estimate.source == 'phone' ? DescribedMeal.offlineNote : '');
  }

  Future<void> _speak() async {
    final ok = await SpeechCapture.listen((words) {
      if (!mounted || words.trim().isEmpty) return;
      _describe.text = words.trim();
      setState(() => _message = null);
    });
    if (!ok && mounted) {
      setState(() => _message = 'Voice stays on the device. It is not available in this build.');
    }
  }

  Future<void> _readLabel(Uint8List jpeg) async {
    if (!await _ensureAiConsent()) return;
    setState(() { _busy = true; _lastJpeg = jpeg; });
    final headers = await ref.read(accountProvider).visionHeaders();
    final client = widget.client ?? VisionClient(headers: headers);
    LabelFood? food;
    try {
      food = await client.readLabel(jpeg);
    } catch (error) {
      debugNote('label', error);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await _openLabel(food);
  }

  Future<void> _openLabel(LabelFood? food) async {
    if (!mounted) return;
    await showSnapSheet<void>(
      context: context,
      title: 'Label',
      expand: true,
      child: LabelFoodSheet(
        food: food,
        note: food == null ? LabelFood.offlineNote : LabelFood.readyNote,
        onSave: (row) => unawaited(ref.read(dbProvider).insertCustomFood(row)),
      ),
    );
  }

  Future<void> _logNow(MealEstimate estimate) async {
    final settings = ref.read(settingsProvider);
    final now = DateTime.now();
    final status = FastingEngine.status(settings.fasting, now);
    await ref.read(dbProvider).insertMeal(mealCompanion(
          estimate,
          timestamp: now.millisecondsSinceEpoch,
          withinWindow: status.inEatingWindow || status.fastingOff,
          source: estimate.source,
        ));
    ref.read(checkInOfferProvider.notifier).ask('meal');
    if (mounted) setState(() => _message = 'Logged.');
  }

  Future<void> _show(MealEstimate estimate, {String note = ''}) async {
    if (!mounted) return;
    await showSnapSheet<void>(
      context: context,
      title: 'Meal',
      expand: true,
      child: Builder(builder: (context) => MealEditor(
        draft: MealDraft(estimate: estimate, photo: _lastJpeg, loggedAt: DateTime.now(), note: note),
        gentle: ref.read(settingsProvider).gentle,
        faith: ref.read(settingsProvider).faith,
        onRetake: () {
          Navigator.of(context).pop();
          setState(() { _tab = 0; _held = null; _issues = {}; });
        },
        onSearch: () {
          Navigator.of(context).pop();
          setState(() => _tab = 2);
        },
        onSave: (edit) async {
          final settings = ref.read(settingsProvider);
          final status = FastingEngine.status(settings.fasting, edit.loggedAt);
          final db = ref.read(dbProvider);
          await db.insertMeal(mealCompanion(
            edit.estimate,
            timestamp: edit.loggedAt.millisecondsSinceEpoch,
            withinWindow: status.inEatingWindow || status.fastingOff,
            note: edit.note,
          ));
          final host = this.context;
          if (host.mounted) {
            await SnapHaptics.light(host, enabled: settings.haptics);
          }
          ref.read(checkInOfferProvider.notifier).ask('meal');
          if (context.mounted) Navigator.of(context).pop();
        },
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        title: const Text('Snap'),
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'), onPress: () => context.pop())],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (_tab == 0) _photo(camera) else if (_tab == 1) _scanner() else _searchPane(),
          const Positioned(left: 0, right: 0, top: 0, child: CheckInBanner()),
          if (_tab != 0)
          Positioned(
            left: 16,
            right: 16,
            top: 8,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(color: const Color(0xCC0A0D10), borderRadius: BorderRadius.circular(999), border: Border.all(color: SnapColors.of(context).hairline)),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    children: [
                      _mode(0, 'Photo'),
                      _mode(1, 'Barcode'),
                      _mode(2, 'Search'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_message != null)
            Positioned(
              left: 16,
              right: 16,
              top: 64,
              bottom: snapNoticeIsCalm(_message!) ? null : 96,
              child: snapNoticeIsCalm(_message!)
                  ? HairlineCard(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _message!,
                        style: TextStyle(color: snapNoticeColor(_message!, SnapColors.of(context)), fontSize: 13),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        SnapErrorState(
                          message: _message!,
                          onRetry: _retry,
                          onUseBarcode: _message == 'Could not read that photo.' || _message == 'Search failed.'
                              ? () => setState(() {
                                    _tab = 1;
                                    _message = null;
                                  })
                              : null,
                          onManual: _offersManual(_message!) ? _manual : null,
                        ),
                        if (_offersManual(_message!)) ...[
                          const SizedBox(height: 12),
                          const RecentMealsQuickLog(maxItems: 2),
                        ],
                      ],
                    ),
            ),
        ],
      ),
    );
  }

  Widget _mode(int index, String label) {
    final on = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: AnimatedContainer(
        duration: SnapMotion.span(context, SnapMotion.short),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: on ? SnapTokens.text : const Color(0x00000000), borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: TextStyle(color: on ? SnapTokens.canvas : SnapTokens.text, fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _photo(CameraController? camera) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (camera != null && camera.value.isInitialized) CameraPreview(camera) else const ColoredBox(color: SnapTokens.canvas),
        if (camera == null || !camera.value.isInitialized) const IgnorePointer(child: Center(child: SnapMark(size: 168))),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xCC0A0D10), Color(0x000A0D10), Color(0x000A0D10), Color(0xE60A0D10)],
                stops: [0, 0.22, 0.62, 1],
              ),
            ),
          ),
        ),
        const IgnorePointer(child: Center(child: _Corners())),
        if (_busy && _issues.isEmpty)
          const Center(
            child: HairlineCard(
              child: SnapAnalyzingState(),
            ),
          ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24 + MediaQuery.viewInsetsOf(context).bottom,
          child: Column(
            children: [
              const _FrameTip(),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  _mode(0, 'Photo'),
                  _mode(1, 'Barcode'),
                  _mode(2, 'Search'),
                ],
              ),
              const SizedBox(height: 10),
              if (_hintOpen)
                FTextField(control: .managed(controller: _hint), label: const Text('Dish hint'))
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: PillButton(label: _hint.text.isEmpty ? 'Add a dish hint' : _hint.text, selected: false, onPress: () => setState(() => _hintOpen = true)),
                ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: PillButton(
                  key: const Key('scan-label'),
                  label: 'Scan a label',
                  selected: _labelNext,
                  onPress: _busy
                      ? null
                      : () {
                          setState(() => _labelNext = true);
                          if (_camera == null) {
                            unawaited(_openLabel(null));
                          }
                        },
                ),
              ),
              const SizedBox(height: 10),
              if (_issues.isNotEmpty && _held != null)
                PhotoQualityWarning(
                  issue: 'This looks ${_issues.map((e) => e.name).join(', ')}. A clearer photo reads more accurately.',
                  onRetake: () => setState(() { _held = null; _issues = {}; }),
                  onContinue: () => _analyze(_held!),
                  continueEnabled: !_busy,
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FButton.icon(onPress: _busy ? null : _gallery, child: const Icon(FLucideIcons.image, size: SnapIcon.header, semanticLabel: 'Choose a photo')),
                    const SizedBox(width: 20),
                    Semantics(
                      button: true,
                      label: 'Take a photo',
                      child: GestureDetector(
                      onTap: _busy ? null : _take,
                      child: Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SnapPalette.of(context).fasting,
                          border: Border.all(color: const Color(0xFFF4F7F8), width: 4),
                        ),
                        child: Text(_busy ? '...' : '', style: SnapType.caption.copyWith(color: SnapPalette.of(context).ink)),
                      ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    if (_camera != null)
                      Semantics(
                        button: true,
                        label: _torch ? 'Turn the light off' : 'Turn the light on',
                        child: GestureDetector(
                        onTap: () async {
                          final next = !_torch;
                          try {
                            await _camera!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
                            if (mounted) setState(() => _torch = next);
                          } catch (error) {
                            debugNote('torch', error);
                          }
                        },
                        child: Icon(_torch ? FLucideIcons.flashlight : FLucideIcons.flashlightOff, color: const Color(0xFFF4F7F8), size: SnapIcon.header),
                        ),
                      )
                    else
                      const SizedBox(width: 24),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _searchPane() {
    return ColoredBox(
      color: SnapTokens.canvas,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 64, 16, 24 + MediaQuery.viewInsetsOf(context).bottom),
        children: [
          DescribeMealCard(
            controller: _describe,
            busy: _busy,
            onEstimate: _describeMeal,
            onSpeak: _speak,
          ),
          const SizedBox(height: 12),
          FTextField(control: .managed(controller: _query), label: const Text('Search dishes and packaged food')),
          const SizedBox(height: 8),
          SnapFade(child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                PillButton(
                  label: 'All',
                  selected: ref.watch(settingsProvider).cuisineId.isEmpty,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(cuisineId: '')),
                ),
                for (final id in CuisineDb.cuisines) ...[
                  const SizedBox(width: 8),
                  PillButton(
                    label: CuisineDb.labels[id] ?? id,
                    selected: ref.watch(settingsProvider).cuisineId == id,
                    onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(cuisineId: id)),
                  ),
                ],
              ],
            ),
          ),
          ),
          const SizedBox(height: 8),
          FButton(onPress: _busy ? null : _search, child: const Text('Search')),
          const SizedBox(height: 12),
          for (final dish in _dishes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HairlineCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dish.english),
                          if (dish.place.isNotEmpty) Text(dish.place, style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
                          if (ObservanceCalendar.fitsMeal(dish.tags, DateTime.now(), ref.watch(settingsProvider).observances))
                            Text(ObservanceCalendar.fitLabel, key: Key('pattern-fit-${dish.key}'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                        ],
                      ),
                    ),
                    TapTarget(
                      onTap: () => unawaited(_logNow(MealEstimate(
                        items: [MealItem(name: dish.english, grams: dish.grams, kcal: dish.kcal, p: dish.p, c: dish.c, f: dish.f)],
                        confidence: 1,
                        source: 'dish',
                        fatAnswered: true,
                      ))),
                      child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('Log it')),
                    ),
                    FButton(
                      variant: .outline,
                      onPress: () => _show(MealEstimate(
                        items: [MealItem(name: dish.english, grams: dish.grams, kcal: dish.kcal, p: dish.p, c: dish.c, f: dish.f)],
                        confidence: 1,
                        source: 'dish',
                      )),
                      child: const Text('Use'),
                    ),
                  ],
                ),
              ),
            ),
          for (final food in _hits)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HairlineCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Expanded(child: Text(food.name)),
                    TapTarget(
                      onTap: () => unawaited(_logNow(MealEstimate(items: [food.item()], confidence: 0.9, source: 'off', fatAnswered: true))),
                      child: const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('Log it')),
                    ),
                    FButton(
                      variant: .outline,
                      onPress: () => _show(MealEstimate(items: [food.item()], confidence: 0.9, source: 'off')),
                      child: const Text('Use'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _scanner() {
    return MobileScanner(
      onDetect: (capture) async {
        final raw = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
        if (raw == null || _busy || _tab != 1) return;
        setState(() => _busy = true);
        await _barcode(raw);
      },
    );
  }
}

bool snapNoticeIsCalm(String message) {
  return message == 'Free scans are used for today.' ||
      message == 'Allow meal analysis in Me before snapping.' ||
      message == 'No product for that barcode.' ||
      message == 'Nothing matched.' ||
      message == 'Camera unavailable. You can still pick a photo.' ||
      message == DescribedMeal.emptyNote ||
      message == 'Voice stays on the device. It is not available in this build.';
}

Color snapNoticeColor(String message, SnapColors colors) => snapNoticeIsCalm(message) ? colors.notice : colors.error;

