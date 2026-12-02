import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../domain/targets.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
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
  var eatingStartMinute = 12 * 60;
  var experience = 'new';
  var wakeHour = 7;
  var mainMeal = 'lunch';
  final weight = TextEditingController(text: '70');
  final height = TextEditingController(text: '170');
  final age = TextEditingController(text: '30');
  final page = PageController();
  final wakeWheel = FixedExtentScrollController(initialItem: 3);

  @override
  void dispose() {
    weight.dispose();
    height.dispose();
    age.dispose();
    page.dispose();
    wakeWheel.dispose();
    super.dispose();
  }

  void _go(int next) {
    setState(() => step = next);
    page.jumpToPage(next);
  }

  void _next() {
    if (step == 4 && !ack) return;
    if (step < 7) {
      _go(step + 1);
      return;
    }
    _finish();
  }

  Future<void> _finish() async {
    final profile = Profile(
      weightKg: double.tryParse(weight.text) ?? 70,
      heightCm: double.tryParse(height.text) ?? 170,
      age: int.tryParse(age.text) ?? 30,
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
    );
    final targets = profile.valid ? TargetCalculator.compute(profile) : null;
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
          weightKg: profile.weightKg,
          heightCm: profile.heightCm,
          age: profile.age,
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
        ));
    if (mounted) context.go('/today');
  }

  Future<void> _signIn() {
    return showFSheet<void>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: 0.72,
      builder: (sheet) => Consumer(
        builder: (context, ref, _) {
          final hub = ref.watch(meHubProvider);
          final account = ref.watch(accountProvider);
          return ListenableBuilder(
            listenable: hub,
            builder: (context, _) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sign in', style: SnapType.sectionTitle),
                  const SizedBox(height: 8),
                  if (hub.notice != null) Text(hub.notice!, style: SnapType.body),
                  if (!account.configured) const Text('This build has no Firebase project.', style: SnapType.body),
                  const SizedBox(height: 8),
                  FButton(variant: .outline, onPress: hub.google, child: const Text('Continue with Google')),
                  if (account.configured) ...[
                    const SizedBox(height: 8),
                    FButton(onPress: () => hub.run(account.signInAnonymous), child: const Text('Anonymous id for scans')),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocked = step == 4 && !ack;
    return FScaffold(
      header: FHeader(title: Text(_title, style: SnapType.sectionTitle)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              key: const Key('ob-steps'),
              children: [
                for (var i = 0; i < 8; i++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.only(right: 4),
                      color: i <= step ? SnapTokens.fasting : SnapColors.of(context).hairline,
                    ),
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
                _feel(),
                _wake(),
                _modes(),
                _health(),
                _body(),
                _building(),
                _plan(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                if (step > 0) ...[
                  Expanded(child: FButton(variant: .outline, onPress: () => _go(step - 1), child: const Text('Back'))),
                  const SizedBox(width: 8),
                ],
                Expanded(child: FButton(key: const Key('ob-next'), onPress: blocked ? null : _next, child: Text(step == 7 ? 'Start' : 'Continue'))),
              ],
            ),
          ),
          if (step == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: FButton(
                key: const Key('ob-just-start'),
                variant: .outline,
                onPress: () => _go(4),
                child: const Text('Just start'),
              ),
            ),
        ],
      ),
    );
  }

  String get _title => switch (step) {
        0 => 'Welcome',
        1 => 'How fasting should feel',
        2 => 'Wake and main meal',
        3 => 'Your modes',
        4 => 'Health acknowledgement',
        5 => 'Body basics',
        6 => 'Building your rhythm',
        _ => 'Your plan',
      };

  Widget _pad(List<Widget> children) {
    return ListView(padding: const EdgeInsets.all(20), children: children);
  }

  Widget _welcome() {
    return _pad([
      const Text('A quiet fasting timer and a meal camera.', style: SnapType.body),
      const SizedBox(height: 16),
      const Center(
        child: StageDial(
          hours: 6,
          stages: Stage.values,
          finish: DialFinish.obsidian,
          headline: 'Early',
          center: '6:00',
          onTap: _noop,
          size: 220,
        ),
      ),
    ]);
  }

  Widget _feel() {
    return _pad([
      const Text('How familiar does fasting feel?', style: SnapType.body),
      const SizedBox(height: 12),
      _choice('New to fasting', experience == 'new', () => setState(() => experience = 'new')),
      _choice('Some practice', experience == 'some', () => setState(() => experience = 'some')),
      _choice('At ease', experience == 'steady', () => setState(() => experience = 'steady')),
    ]);
  }

  Widget _wake() {
    return _pad([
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
    return _pad([
      const Text('Choose what should stay quiet.', style: SnapType.body),
      const SizedBox(height: 12),
      _choice('Gentle mode hides numbers', gentle, () => setState(() => gentle = !gentle)),
      _choice('Faith fasting, no points or levels', faith, () => setState(() => faith = !faith)),
      _choice('Cap fasts at 14 hours', gentleSupport, () => setState(() => gentleSupport = !gentleSupport)),
      _choice('Pregnancy, fasting off', pregnant, () => setState(() => pregnant = !pregnant)),
    ]);
  }

  Widget _health() {
    return _pad([
      const Text('Fasting is not right for everyone. This acknowledgement is required before the app opens.', style: SnapType.body),
      const SizedBox(height: 16),
      FSwitch(
        key: const Key('ob-ack'),
        value: ack,
        onChange: (value) => setState(() => ack = value),
        label: const Text('I understand this is not medical advice'),
      ),
    ]);
  }

  Widget _body() {
    return _pad([
      const Text('Optional. You can change this later.', style: SnapType.body),
      const SizedBox(height: 12),
      _stepper('Weight', weight, 1),
      _stepper('Height', height, 1),
      _stepper('Age', age, 1),
      const SizedBox(height: 8),
      Text('Body', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      _choice('Woman', sex == 'female', () => setState(() => sex = 'female')),
      _choice('Man', sex == 'male', () => setState(() => sex = 'male')),
      Text('Aim', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      _choice('Lose a little', goal == 'lose', () => setState(() => goal = 'lose')),
      _choice('Stay steady', goal == 'maintain', () => setState(() => goal = 'maintain')),
      _choice('Gain a little', goal == 'gain', () => setState(() => goal = 'gain')),
      Text('Days', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
      _choice('Restful', activity == 'sedentary', () => setState(() => activity = 'sedentary')),
      _choice('Light', activity == 'light', () => setState(() => activity = 'light')),
      _choice('Steady', activity == 'moderate', () => setState(() => activity = 'moderate')),
      _choice('Active', activity == 'active', () => setState(() => activity = 'active')),
      _choice('Lively', activity == 'very', () => setState(() => activity = 'very')),
      if (gentle) ...[
        const SizedBox(height: 8),
        FButton(variant: .outline, onPress: () => _go(6), child: const Text('Skip')),
      ],
    ]);
  }

  Widget _building() {
    return _pad([
      const Text('Reading your answers', style: SnapType.body),
      const SizedBox(height: 8),
      const Text('Setting the window', style: SnapType.body),
      const SizedBox(height: 8),
      const Text('Your plan is ready', style: SnapType.body),
    ]);
  }

  Widget _plan() {
    final motion = HapticsService.motionAllowed(context);
    return _pad([
      if (!gentle)
        Center(
          child: StageDial(
            hours: motion ? 8 : 8,
            stages: RhythmRules.dialStages(gentle: gentle, cap: gentleSupport, faith: faith),
            finish: DialFinish.obsidian,
            headline: faith ? 'Fasting' : 'Early',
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
      FButton(variant: .ghost, onPress: _signIn, child: const Text('Already have an account? Sign in')),
    ]);
  }

  Widget _choice(String label, bool selected, VoidCallback onPress) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FButton(variant: selected ? .primary : .outline, onPress: onPress, child: Text(label)),
    );
  }

  Widget _stepper(String label, TextEditingController controller, int delta) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: SnapType.body)),
          FButton(
            variant: .outline,
            onPress: () {
              final next = (double.tryParse(controller.text) ?? 0) - delta;
              controller.text = next.toStringAsFixed(0);
            },
            child: const Text('−'),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(controller.text, style: SnapType.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
          FButton(
            variant: .outline,
            onPress: () {
              final next = (double.tryParse(controller.text) ?? 0) + delta;
              controller.text = next.toStringAsFixed(0);
            },
            child: const Text('+'),
          ),
        ],
      ),
    );
  }
}

void _noop() {}
