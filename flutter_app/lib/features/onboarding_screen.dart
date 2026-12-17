import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/diet.dart';
import '../domain/fasting.dart';
import '../domain/platform_guidance.dart';
import '../domain/rhythm.dart';
import '../domain/body_entry.dart';
import '../domain/targets.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/diet_picker.dart';
import '../widgets/snap_scene.dart';
import '../widgets/stage_dial.dart';
import 'me_hub.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  var step = 0;
  var faith = false;
  var gentle = false;
  var gentleSupport = false;
  var ack = false;
  var sex = 'male';
  var goal = 'maintain';
  var activity = 'light';
  var pregnant = false;
  var protocolId = '16:8';
  var bodySkipped = false;
  var eatingStartMinute = 12 * 60;
  var experience = 'new';
  var diet = '';
  var wakeHour = 7;
  var mainMeal = 'lunch';
  final weight = TextEditingController(text: '70');
  final height = TextEditingController(text: '170');
  final age = TextEditingController(text: '30');
  final page = PageController();
  final wakeWheel = FixedExtentScrollController(initialItem: 3);

  @override
  void initState() {
    super.initState();
    weight.addListener(_bodyChanged);
    height.addListener(_bodyChanged);
    age.addListener(_bodyChanged);
  }

  void _bodyChanged() {
    bodySkipped = false;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    weight.removeListener(_bodyChanged);
    height.removeListener(_bodyChanged);
    age.removeListener(_bodyChanged);
    weight.dispose();
    height.dispose();
    age.dispose();
    _hold?.cancel();
    page.dispose();
    wakeWheel.dispose();
    super.dispose();
  }

  void _go(int next) {
    unawaited(SnapHaptics.selection(context, enabled: ref.read(settingsProvider).haptics));
    setState(() => step = next);
    if (HapticsService.reduceMotionOf(context)) {
      page.jumpToPage(next);
      return;
    }
    page.animateToPage(next, duration: SnapMotion.medium, curve: SnapMotion.standard);
  }

  void _next() {
    if (step == 3 && !ack) return;
    if (step < 5) {
      _go(step + 1);
      return;
    }
    _finish();
  }

  Future<void> _finish() async {
    final body = BodyEntry.read(skipped: bodySkipped, weight: weight.text, height: height.text, age: age.text);
    final profile = body.known
        ? Profile(
      weightKg: body.weightKg!,
      heightCm: body.heightCm!,
      age: body.age!,
      sex: sex == 'female' ? Sex.female : Sex.male,
      goal: switch (goal) {
        'lose' => Goal.lose,
        'gain' => Goal.gain,
        _ => Goal.maintain,
      },
      activity: switch (activity) {
        'sedentary' => Activity.sedentary,
        'moderate' => Activity.moderate,
        'active' => Activity.active,
        'very' => Activity.veryActive,
        _ => Activity.light,
      },
    )
        : null;
    final targets = profile != null && profile.valid ? TargetCalculator.compute(profile) : null;
    final current = ref.read(settingsProvider);
    await ref.read(settingsProvider.notifier).update(current.copyWith(
          onboarded: true,
          healthAck: true,
          faith: faith,
          gentle: gentle,
          gentleSupport: gentleSupport,
          sex: sex,
          goal: goal,
          activity: activity,
          clearBody: profile == null,
          weightKg: profile?.weightKg,
          heightCm: profile?.heightCm,
          age: profile?.age,
          calorieTarget: targets?.calories ?? current.calorieTarget,
          proteinTarget: targets?.proteinG ?? current.proteinTarget,
          carbTarget: targets?.carbsG ?? current.carbTarget,
          fatTarget: targets?.fatG ?? current.fatTarget,
          pregnant: pregnant,
          protocolId: protocolId,
          eatingStartMinute: eatingStartMinute,
          quizWake: wakeHour * 60,
          quizExp: experience,
          quizMain: mainMeal,
          diet: diet,
        ));
    if (mounted) context.go('/today');
  }

  Future<void> _signIn() {
    return showSnapSheet<void>(
      context: context,
      title: 'Sign in',
      child: Consumer(
        builder: (context, ref, _) {
          final hub = ref.watch(meHubProvider);
          final account = ref.watch(accountProvider);
          return ListenableBuilder(
            listenable: hub,
            builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hub.notice != null) Text(hub.notice!, style: SnapType.body),
                  if (!account.configured) ...[
                    const Text('This build has no Firebase project.', style: SnapType.body),
                    const SizedBox(height: 8),
                    const Text(PlatformGuidance.onboardingSignInMissing, style: SnapType.body),
                  ],
                  const SizedBox(height: 8),
                  FButton(variant: .outline, onPress: hub.google, child: const Text('Continue with Google')),
                  if (account.configured) ...[
                    const SizedBox(height: 8),
                    FButton(onPress: () => hub.run(account.signInAnonymous), child: const Text('Anonymous id for scans')),
                  ],
                ],
              ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocked = step == 3 && !ack;
    return FScaffold(
      header: FHeader(title: Text(_title, style: SnapType.sectionTitle)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(SnapSpace.s5, SnapSpace.s2, SnapSpace.s5, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Step ${step + 1} of 6', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                const SizedBox(height: 6),
                Row(
              key: const Key('ob-steps'),
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.only(right: 4),
                      color: i <= step ? SnapPalette.of(context).fasting : SnapColors.of(context).hairline,
                    ),
                  ),
              ],
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: page,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _welcome(),
                _feelWake(),
                _modes(),
                _health(),
                _body(),
                _plan(),
              ],
            ),
          ),
          if (step == 0)
            Center(
              child: TapTarget(
                key: const Key('ob-just-start'),
                onTap: () => _go(3),
                child: const Center(child: Text('Just start', style: SnapType.label)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(SnapSpace.s5, SnapSpace.s2, SnapSpace.s5, SnapSpace.s4),
            child: Row(
              children: [
                if (step > 0) ...[
                  Expanded(child: SnapButton(variant: .outline, onPress: () => _go(step - 1), label: 'Back')),
                  const SizedBox(width: 8),
                ],
                Expanded(child: SnapButton(key: const Key('ob-next'), onPress: blocked ? null : _next, label: step == 5 ? 'Start' : 'Continue')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _title => switch (step) {
        0 => 'Welcome',
        1 => 'Feel and wake',
        2 => 'Your modes',
        3 => 'Health acknowledgement',
        4 => 'Body basics',
        _ => 'Your plan',
      };

  bool get _bodyUnclear => double.tryParse(weight.text) == null || double.tryParse(height.text) == null || int.tryParse(age.text) == null;

  Widget _pad(int scene, List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(SnapSpace.s6, SnapSpace.s2, SnapSpace.s6, SnapSpace.s6),
      children: [
        Center(child: SnapScene(seed: scene, size: 120)),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _welcome() {
    final ink = SnapPalette.of(context).fasting;
    final paper = SnapColors.of(context).canvas;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ink.withValues(alpha: 0.30), paper],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final tall = constraints.maxHeight >= 520 && scale < 1.35;
          final mark = tall ? 72.0 : 56.0;
          final room = constraints.maxHeight - mark - 8 - (56 * scale) - 28;
          final dial = room.clamp(148.0, 420.0);
          final body = Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SnapMark(size: mark),
                const SizedBox(height: 8),
                const Text('A quiet fasting timer and a meal camera.', style: SnapType.body, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Center(
                  child: StageDial(
                    hours: 6,
                    stages: Stage.values,
                    finish: DialFinish.obsidian,
                    headline: Stage.early.label,
                    center: '6:00',
                    onTap: _noop,
                    size: dial,
                  ),
                ),
              ],
            ),
          );
          if (tall) return SizedBox(height: constraints.maxHeight, child: body);
          return SingleChildScrollView(child: body);
        },
      ),
    );
  }

  Widget _feelWake() {
    return _pad(1, [
      const Text('How familiar does fasting feel?', style: SnapType.body),
      const SizedBox(height: 12),
      _choice('New to fasting', experience == 'new', () => setState(() => experience = 'new')),
      _choice('Some practice', experience == 'some', () => setState(() => experience = 'some')),
      _choice('At ease', experience == 'steady', () => setState(() => experience = 'steady')),
      const SizedBox(height: 12),
      const Text('When do you usually wake?', style: SnapType.body),
      const SizedBox(height: 8),
      SizedBox(
        height: 120,
        child: ListWheelScrollView.useDelegate(
          itemExtent: 36,
          controller: wakeWheel,
          onSelectedItemChanged: (index) => setState(() => wakeHour = index + 4),
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: 8,
            builder: (context, index) => Center(child: Text('${index + 4}:00', style: SnapType.sectionTitle.copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text('Main meal', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      const SizedBox(height: 8),
      _choice('Breakfast', mainMeal == 'breakfast', () => setState(() => mainMeal = 'breakfast')),
      _choice('Lunch', mainMeal == 'lunch', () => setState(() => mainMeal = 'lunch')),
      _choice('Dinner', mainMeal == 'dinner', () => setState(() => mainMeal = 'dinner')),
    ]);
  }

  Widget _modes() {
    return _pad(2, [
      const Text('Choose what should stay quiet.', style: SnapType.body),
      const SizedBox(height: 12),
      FSwitch(value: gentle, label: const Text('Gentle'), description: const Text('Hides raw numbers and the longest stages.'), onChange: (v) => setState(() => gentle = v)),
      FSwitch(value: faith, label: const Text('Faith fasting'), description: const Text('A plain fast. No points, levels, or imagery.'), onChange: (v) => setState(() => faith = v)),
      FSwitch(value: gentleSupport, label: const Text('14 hour cap'), description: const Text('Keeps the fast inside a shorter day.'), onChange: (v) => setState(() => gentleSupport = v)),
      FSwitch(value: pregnant, label: const Text('Pregnancy'), description: const Text('Turns fasting targets off.'), onChange: (v) => setState(() => pregnant = v)),
      const SizedBox(height: 16),
      DietPicker(
        selected: DietKindCodec.parse(diet),
        onChanged: (kind) => setState(() => diet = DietKindCodec.id(kind)),
        caption: 'Optional. Suggestions follow it. You can change this in Settings.',
      ),
      const SizedBox(height: 12),
      Center(
        child: StageDial(
          hours: 6,
          stages: RhythmRules.dialStages(gentle: gentle, cap: gentleSupport, faith: faith),
          finish: DialFinish.obsidian,
          headline: gentle || faith ? 'Fasting' : Stage.early.label,
          center: gentle || faith ? 'Fasting' : '6:00',
          gentle: gentle,
          faith: faith,
          cap: gentleSupport,
          onTap: _noop,
          size: 140,
        ),
      ),
    ]);
  }

  Widget _health() {
    return _pad(3, [
      const Text('Fasting is not right for everyone. This acknowledgement is required before the app opens.', style: SnapType.body),
      const SizedBox(height: 16),
      FSwitch(
        key: const Key('ob-ack'),
        value: ack,
        onChange: (value) => setState(() => ack = value),
        label: const Text('I understand this is not medical advice'),
      ),
      const SizedBox(height: 12),
      const Text(PlatformGuidance.onboardingHealth, style: SnapType.body),
    ]);
  }

  Widget _body() {
    return _pad(4, [
      const Text(PlatformGuidance.onboardingSkipBody, style: SnapType.body),
      if (_bodyUnclear) ...[
        const SizedBox(height: 8),
        Text(PlatformGuidance.onboardingUnclearBody, style: SnapType.caption.copyWith(color: SnapColors.of(context).notice)),
      ],
      const SizedBox(height: 12),
      _stepper('Weight', weight, 1),
      _stepper('Height', height, 1),
      _stepper('Age', age, 1),
      const SizedBox(height: 8),
      Text('Body', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      _segment(['Woman', 'Man'], sex == 'female' ? 0 : 1, (i) => setState(() => sex = i == 0 ? 'female' : 'male')),
      Text('Aim', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      _segment(['Lose a little', 'Stay steady', 'Gain a little'], goal == 'lose' ? 0 : goal == 'gain' ? 2 : 1, (i) => setState(() => goal = const ['lose', 'maintain', 'gain'][i])),
      Text('Days', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      _days(),
      const SizedBox(height: 8),
      SnapButton(variant: .outline, onPress: () {
        setState(() => bodySkipped = true);
        _go(5);
      }, label: 'Skip'),
    ]);
  }

  Widget _plan() {
    final motion = HapticsService.motionAllowed(context);
    return _pad(5, [
      if (!gentle)
        Center(
          child: StageDial(
            hours: motion ? 8 : 8,
            stages: RhythmRules.dialStages(gentle: gentle, cap: gentleSupport, faith: faith),
            finish: DialFinish.obsidian,
            headline: faith ? 'Fasting' : Stage.early.label,
            center: gentle || faith ? 'Fasting' : '8:00',
            onTap: _noop,
            size: 200,
          ),
        ),
      if (!gentle) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            FButton(variant: .outline, onPress: () => setState(() => eatingStartMinute = (eatingStartMinute - 60 + 1440) % 1440), child: const Text('-1 h')),
            const SizedBox(width: 8),
            const Text('Window', style: SnapType.body),
            const SizedBox(width: 8),
            FButton(variant: .outline, onPress: () => setState(() => eatingStartMinute = (eatingStartMinute + 60) % 1440), child: const Text('+1 h')),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final protocol in Protocol.all)
              if (FastingEngine.protocolAllowed(protocol, gentleSupport: gentleSupport))
                FButton(
                  variant: protocolId == protocol.id ? .primary : .outline,
                  onPress: () => setState(() => protocolId = protocol.id),
                  child: Text(protocol.label),
                ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      SnapButton(variant: .ghost, onPress: _signIn, label: 'Already have an account? Sign in'),
    ]);
  }

  Widget _choice(String label, bool selected, VoidCallback onPress) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SnapButton(variant: selected ? .primary : .outline, onPress: onPress, label: label),
    );
  }

  Timer? _hold;

  void _bump(TextEditingController controller, int delta) {
    final next = (double.tryParse(controller.text) ?? 0) + delta;
    controller.text = next.clamp(1, 400).toStringAsFixed(0);
    setState(() {});
  }

  Widget _holdButton(String glyph, VoidCallback tick) {
    return Listener(
      onPointerDown: (_) {
        _hold?.cancel();
        _hold = holdRepeat(tick);
      },
      onPointerUp: (_) => _hold?.cancel(),
      onPointerCancel: (_) => _hold?.cancel(),
      child: FButton(variant: .outline, onPress: tick, child: Text(glyph)),
    );
  }

  Widget _stepper(String label, TextEditingController controller, int delta) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: FTextField(control: .managed(controller: controller), label: Text(label), keyboardType: TextInputType.number)),
          const SizedBox(width: 8),
          _holdButton('−', () => _bump(controller, -delta)),
          const SizedBox(width: 8),
          _holdButton('+', () => _bump(controller, delta)),
        ],
      ),
    );
  }

  Widget _segment(List<String> labels, int selected, ValueChanged<int> onPick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < labels.length; i++)
            PillButton(label: labels[i], selected: selected == i, onPress: () => onPick(i)),
        ],
      ),
    );
  }

  Widget _days() {
    const labels = ['Restful', 'Light', 'Steady', 'Active', 'Lively'];
    const ids = ['sedentary', 'light', 'moderate', 'active', 'very'];
    final index = ids.indexOf(activity).clamp(0, 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(labels[index], style: SnapType.body),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              onTapDown: (details) {
                final next = (details.localPosition.dx / constraints.maxWidth * 5).floor().clamp(0, 4);
                setState(() => activity = ids[next]);
              },
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(height: 4, color: SnapColors.of(context).hairline),
                    Positioned(
                      left: constraints.maxWidth * index / 4,
                      child: Container(width: 18, height: 18, decoration: BoxDecoration(color: SnapPalette.of(context).fasting, shape: BoxShape.circle)),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

void _noop() {}
