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
import '../data/db.dart';
import '../data/food_api.dart';
import '../data/vision_client.dart';
import '../domain/cuisine.dart';
import '../domain/described_meal.dart';
import '../domain/diet.dart';
import '../domain/fasting.dart';
import '../domain/food_gate.dart';
import '../domain/food_lexicon.dart';
import '../domain/food_match.dart';
import '../domain/food_recall.dart';
import '../domain/local_plate.dart';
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
import '../theme/diet_palette.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/ai_consent.dart';
import '../widgets/chrome.dart';
import '../widgets/snap_scene.dart';
import '../widgets/describe_meal_card.dart';
import '../widgets/label_food_sheet.dart';
import '../widgets/meal_editor.dart';
import 'capture_guide.dart';
import 'food_select.dart';
import 'persist.dart';
import 'quick_actions.dart';
import 'snap_enhancements.dart';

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
  var _notFood = false;
  String? _message;
  String? _lastBarcode;
  final _hint = TextEditingController();
  final _query = TextEditingController();
  final _describe = TextEditingController();
  var _labelNext = false;
  FoodCategory? _category;
  List<PackagedFood> _hits = const [];

  @override
  void initState() {
    super.initState();
    _message = widget.initialMessage;
    _query.addListener(() {
      if (mounted) setState(() {});
    });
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

  Future<void> _analyze(Uint8List jpeg, {bool force = false}) async {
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
    setState(() { _busy = true; _issues = {}; _held = jpeg; _lastJpeg = jpeg; _notFood = false; });
    if (!force && FoodGateCheck.assess(jpeg) == FoodGate.unlikely) {
      if (mounted) setState(() { _busy = false; _notFood = true; });
      return;
    }
    final cuisine = ref.read(cuisineProvider).value;
    final local = LocalPlate.fromHint(cuisine, _hint.text, fixes: FoodFixes.decode(settings.dishFixes));
    if (local != null) {
      if (!mounted) return;
      setState(() { _busy = false; _held = null; });
      await _show(local, photo: jpeg);
      return;
    }
    final headers = await ref.read(accountProvider).visionHeaders(allowAnonymous: true);
    final client = widget.client ?? VisionClient(headers: headers);
    MealEstimate estimate;
    try {
      estimate = await client.analyzeJpeg(jpeg, hint: _hint.text, dishes: cuisine);
    } catch (error) {
      debugNote('analyze', error);
      if (mounted) setState(() { _busy = false; _message = snapLookupNote; });
      return;
    }
    if (!mounted) return;
    if (snapHoldPhoto(estimate.status)) {
      setState(() { _busy = false; _message = snapFailureNote(estimate.status); });
      return;
    }
    setState(() { _busy = false; _held = null; });
    await _show(estimate, photo: jpeg, spendScan: ScanAccounting.countsTowardQuota(estimate));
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

  List<Dish> _localDishes() {
    final db = ref.read(cuisineProvider).value;
    if (db == null) return const [];
    final settings = ref.read(settingsProvider);
    return [
      for (final hit in FoodMatch.rank(
        db,
        _query.text,
        cuisine: settings.cuisineId,
        diet: DietKindCodec.parse(settings.diet),
        prefs: settings.foodPrefs,
        regions: settings.regions,
        category: _category,
      ))
        hit.dish,
    ];
  }

  Future<void> _search() async {
    setState(() => _busy = true);
    final local = _localDishes();
    try {
      final hits = await (widget.foods ?? OpenFoodFacts()).search(_query.text);
      if (!mounted) return;
      setState(() {
        _hits = hits;
        _busy = false;
        _message = hits.isEmpty && local.isEmpty ? 'Nothing matched.' : null;
      });
    } catch (error) {
      debugNote('food search', error);
      if (!mounted) return;
      setState(() {
        _hits = const [];
        _busy = false;
        _message = local.isEmpty ? 'Search failed.' : null;
      });
    }
  }

  Future<void> _openDish(Dish dish, {int? grams}) async {
    final item = MealItem(
      name: dish.english,
      grams: grams ?? dish.grams,
      kcal: grams == null ? dish.kcal : (dish.kcal * grams / dish.grams).round(),
      p: grams == null ? dish.p : dish.p * grams / dish.grams,
      c: grams == null ? dish.c : dish.c * grams / dish.grams,
      f: grams == null ? dish.f : dish.f * grams / dish.grams,
    );
    await _show(MealEstimate(items: [item], confidence: 1, source: 'dish', fatAnswered: true));
  }

  Future<void> _openRecalled(RecalledFood food) async {
    await _show(MealEstimate(items: [food.item], confidence: 1, source: food.pinned ? 'pin' : 'recent', fatAnswered: true));
  }

  Future<void> _thali() async {
    final db = ref.read(cuisineProvider).value;
    if (db == null) {
      setState(() => _message = 'The food list is still loading.');
      return;
    }
    final settings = ref.read(settingsProvider);
    final dishes = FoodMatch.thali(db, DietKindCodec.parse(settings.diet), prefs: settings.foodPrefs);
    if (dishes.isEmpty) {
      setState(() => _message = 'No thali matched this preference.');
      return;
    }
    await _show(MealEstimate(
      items: [
        for (final dish in dishes) MealItem(name: dish.english, grams: dish.grams, kcal: dish.kcal, p: dish.p, c: dish.c, f: dish.f),
      ],
      confidence: 1,
      source: 'thali',
      fatAnswered: true,
      nameOverride: 'Thali',
    ));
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
    final headers = await ref.read(accountProvider).visionHeaders(allowAnonymous: true);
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
    final headers = await ref.read(accountProvider).visionHeaders(allowAnonymous: true);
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

  Future<void> _show(MealEstimate estimate, {String note = '', Uint8List? photo, bool spendScan = false}) async {
    if (!mounted) return;
    await showSnapSheet<void>(
      context: context,
      title: 'Meal',
      expand: true,
      child: Builder(builder: (context) {
        final settings = ref.read(settingsProvider);
        final diet = DietKindCodec.parse(settings.diet);
        final db = ref.read(cuisineProvider).value;
        final guess = estimate.items.isEmpty ? estimate.name : estimate.items.first.name;
        final suggestions = db == null
            ? const <FoodHit>[]
            : FoodMatch.suggestions(
                db: db,
                guess: guess,
                diet: diet,
                prefs: settings.foodPrefs,
                fixes: FoodFixes.decode(settings.dishFixes),
              );
        final dark = SnapCanvas.darkOf(context);
        return SnapPaletteScope(
          palette: DietPalette.scope(diet, dark: dark, fallback: SnapPalette.of(context)),
          child: MealEditor(
        draft: MealDraft(estimate: estimate, photo: photo, loggedAt: DateTime.now(), note: note),
        gentle: settings.gentle,
        faith: settings.faith,
        diet: diet,
        suggestions: suggestions,
        onSuggestion: (hit) {
          final next = FoodFixes.learn(FoodFixes.decode(settings.dishFixes), guess, hit.dish.english);
          unawaited(ref.read(settingsProvider.notifier).patch((current) => current.copyWith(dishFixes: FoodFixes.encode(next))));
        },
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
          await logMeal(
            db: ref.read(dbProvider),
            settings: ref.read(settingsProvider.notifier),
            edit: edit,
            withinWindow: status.inEatingWindow || status.fastingOff,
            photo: photo,
            spendScan: spendScan,
          );
          final host = this.context;
          if (host.mounted) {
            await SnapHaptics.light(host, enabled: settings.haptics);
          }
          ref.read(checkInOfferProvider.notifier).ask('meal');
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
        );
      }),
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
        if (camera == null || !camera.value.isInitialized) const IgnorePointer(child: Center(child: ShutterMark(size: 168))),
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
        CaptureCorners(color: _dietTone(context)?.accent ?? const Color(0xFFF2F5F7)),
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
              CaptureGuide(accent: _dietTone(context)?.accent ?? const Color(0xFFF4F7F8)),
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
              if (_notFood && _held != null)
                FoodGateNotice(
                  onRetake: () => setState(() { _held = null; _notFood = false; }),
                  onSend: () => _analyze(_held!, force: true),
                  onType: () => setState(() { _notFood = false; _tab = 2; }),
                  sendEnabled: !_busy,
                )
              else if (_issues.isNotEmpty && _held != null)
                PhotoQualityWarning(
                  issue: CaptureGuidance.issueCopy(_issues),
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
                            color: _dietTone(context)?.accent ?? SnapPalette.of(context).fasting,
                            border: Border.all(color: const Color(0xFFF4F7F8), width: 4),
                          ),
                          child: Text(_busy ? '...' : '', style: SnapType.caption.copyWith(color: _dietTone(context)?.ink ?? SnapPalette.of(context).ink)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    if (_camera != null)
                      Semantics(
                        button: true,
                        label: _torch ? 'Turn the light off' : 'Turn the light on',
                        child: TapTarget(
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

  DietTone? _dietTone(BuildContext context) {
    final diet = DietKindCodec.parse(ref.watch(settingsProvider).diet);
    if (diet == DietKind.unset) return null;
    return DietPalette.of(diet, dark: SnapCanvas.darkOf(context));
  }

  bool _recallOk(RecalledFood food) {
    final db = ref.read(cuisineProvider).value;
    final settings = ref.read(settingsProvider);
    final diet = DietKindCodec.parse(settings.diet);
    if (db == null) return true;
    final known = FoodMatch.best(db, food.name, minScore: 100);
    if (known == null) return true;
    return FoodMatch.best(db, food.name, diet: diet, prefs: settings.foodPrefs, minScore: 100) != null;
  }

  Widget _searchPane() {
    ref.watch(cuisineProvider);
    final settings = ref.watch(settingsProvider);
    final diet = DietKindCodec.parse(settings.diet);
    final meals = ref.watch(mealsProvider).value ?? const <MealRow>[];
    final recent = FoodRecall.recent(meals).where(_recallOk).toList();
    final favourites = FoodRecall.favourites(meals).where(_recallOk).toList();
    final frequent = FoodRecall.frequent(meals).where(_recallOk).toList();
    return ColoredBox(
      color: SnapColors.of(context).canvas,
      child: SnapPaletteScope(
        palette: DietPalette.scope(diet, dark: SnapCanvas.darkOf(context), fallback: SnapPalette.of(context)),
        child: FoodSelectPane(
          query: _query,
          diet: diet,
          gentle: settings.gentle,
          category: _category,
          onCategory: (slot) => setState(() => _category = slot),
          recent: recent,
          favourites: favourites,
          frequent: frequent,
          dishes: _localDishes(),
          packaged: _hits,
          busy: _busy,
          onDish: (dish) => unawaited(_openDish(dish)),
          onPortion: (dish, portion) => unawaited(_openDish(dish, grams: portion.grams)),
          onRecalled: (food) => unawaited(_openRecalled(food)),
          onPackaged: (food) => unawaited(_show(MealEstimate(items: [food.item()], confidence: 0.9, source: 'off', fatAnswered: true))),
          onThali: () => unawaited(_thali()),
          onPackagedSearch: () => unawaited(_search()),
          leading: DescribeMealCard(
            controller: _describe,
            busy: _busy,
            onEstimate: _describeMeal,
            onSpeak: _speak,
          ),
          observances: settings.observances,
        ),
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
  return message == 'Logged.' ||
      message.endsWith('ready to log.') ||
      message == 'Free scans are used for today.' ||
      message == 'Allow meal analysis in Me before snapping.' ||
      message == 'No product for that barcode.' ||
      message == 'Nothing matched.' ||
      message == 'Camera unavailable. You can still pick a photo.' ||
      message == DescribedMeal.emptyNote ||
      message == 'Voice stays on the device. It is not available in this build.' ||
      message == 'Logged.' ||
      message == 'The food list is still loading.' ||
      message == 'No thali matched this preference.';
}

Color snapNoticeColor(String message, SnapColors colors) => snapNoticeIsCalm(message) ? colors.notice : colors.error;

