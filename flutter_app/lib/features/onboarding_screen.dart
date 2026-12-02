import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/targets.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';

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
  final weight = TextEditingController(text: '70');
  final height = TextEditingController(text: '170');
  final age = TextEditingController(text: '30');

  @override
  void dispose() {
    weight.dispose();
    height.dispose();
    age.dispose();
    super.dispose();
  }

  void _next() {
    if (step == 2 && !ack) return;
    if (step < 3) {
      setState(() => step += 1);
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
        ));
    if (mounted) context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader(title: Text(_title)),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(_body, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 20),
          ..._controls(),
          const SizedBox(height: 24),
          FButton(key: const Key('ob-next'), onPress: _next, child: Text(step == 3 ? 'Start' : 'Continue')),
          if (step == 0) ...[
            const SizedBox(height: 8),
            FButton(
              key: const Key('ob-just-start'),
              variant: .outline,
              onPress: () => setState(() => step = 2),
              child: const Text('Just start'),
            ),
          ],
        ],
      ),
    );
  }

  String get _title => switch (step) {
        0 => 'SnapFast',
        1 => 'How fasting should feel',
        2 => 'Health acknowledgement',
        _ => 'Your targets',
      };

  String get _body => switch (step) {
        0 => 'A quiet fasting timer and a meal camera. Missed days pause. Nothing here is medical advice.',
        1 => 'Gentle mode hides calorie numbers. Faith fasting is free, including Ramadan, and it has no points, levels, or religious imagery.',
        2 => 'Fasting is not right for everyone. This acknowledgement is required before the app opens.',
        _ => 'Mifflin–St Jeor estimate. You can change it later. Not a prescription.',
      };

  List<Widget> _controls() {
    final current = switch (step) {
      1 => [
          FSwitch(value: gentle, onChange: (v) => setState(() => gentle = v), label: const Text('Gentle mode')),
          const SizedBox(height: 12),
          FSwitch(value: gentleSupport, onChange: (v) => setState(() => gentleSupport = v), label: const Text('Cap fasts at 14 hours')),
          const SizedBox(height: 12),
          FSwitch(value: faith, onChange: (v) => setState(() => faith = v), label: const Text('Faith fasting')),
        ],
      2 => [
          FCheckbox(
            key: const Key('ob-ack'),
            value: ack,
            onChange: (v) => setState(() => ack = v),
            label: const Text('I understand this is not medical advice'),
          ),
          if (!ack) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Tick the acknowledgement to continue.', style: TextStyle(color: SnapTokens.error, fontSize: 12))),
        ],
      3 => [
          FTextField(control: .managed(controller: weight), label: const Text('Weight, kg'), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          FTextField(control: .managed(controller: height), label: const Text('Height, cm'), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          FTextField(control: .managed(controller: age), label: const Text('Age'), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          _choice('Sex', sex, const ['male', 'female'], (v) => sex = v),
          _choice('Goal', goal, const ['lose', 'maintain', 'gain'], (v) => goal = v),
          _choice('Activity', activity, const ['sedentary', 'light', 'moderate', 'active', 'very'], (v) => activity = v),
          const SizedBox(height: 12),
          Text(_preview(), style: const TextStyle(color: SnapTokens.meal)),
        ],
      _ => <Widget>[],
    };
    return current;
  }

  Widget _choice(String label, String value, List<String> options, ValueChanged<String> onPick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          Text(label, style: const TextStyle(color: SnapTokens.label, fontSize: 12)),
          for (final option in options)
            FButton(
              variant: value == option ? .primary : .outline,
              onPress: () => setState(() => onPick(option)),
              child: Text(option),
            ),
        ],
      ),
    );
  }

  String _preview() {
    final profile = Profile(
      weightKg: double.tryParse(weight.text) ?? 0,
      heightCm: double.tryParse(height.text) ?? 0,
      age: int.tryParse(age.text) ?? 0,
      sex: sex == 'female' ? Sex.female : Sex.male,
      goal: switch (goal) {
        'lose' => Goal.lose,
        'gain' => Goal.gain,
        _ => Goal.maintain,
      },
      activity: Activity.light,
    );
    if (!profile.valid) return 'Enter a realistic weight, height, and age.';
    if (gentle) return 'Targets stay hidden in gentle mode.';
    final t = TargetCalculator.compute(profile);
    return '${t.calories} kcal · P ${t.proteinG} g · C ${t.carbsG} g · F ${t.fatG} g';
  }
}
