import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/cuisine.dart';
import '../domain/fasting.dart';
import '../domain/quiz.dart';
import '../domain/targets.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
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
  var cuisineId = '';
  final regions = <String>{};
  final foodPrefs = <String>{};
  final observances = <String>{};
  final weight = TextEditingController(text: '70');
  final height = TextEditingController(text: '170');
  final age = TextEditingController(text: '30');

  @override
  void initState() {
    super.initState();
    for (final controller in [weight, height, age]) {
      controller.addListener(() {
        if (mounted) setState(() {});
      });
    }
  }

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
          pregnant: pregnant,
          protocolId: protocolId,
          eatingStartMinute: eatingStartMinute,
          cuisineId: cuisineId,
          regions: regions,
          foodPrefs: foodPrefs,
          observances: observances,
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
                  const Text('Sign in', style: TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  if (hub.notice != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(hub.notice!)),
                  if (!account.configured)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('This build has no Firebase project.'),
                    ),
                  FButton(variant: .outline, onPress: hub.google, child: const Text('Continue with Google')),
                  if (account.configured) ...[
                    const SizedBox(height: 8),
                    FTextField(control: .managed(controller: hub.email), label: const Text('Email'), keyboardType: TextInputType.emailAddress),
                    const SizedBox(height: 8),
                    FTextField(control: .managed(controller: hub.password), label: const Text('Password'), obscureText: true),
                    const SizedBox(height: 8),
                    FButton(onPress: () => hub.run(() => account.signInEmail(hub.email.text, hub.password.text)), child: const Text('Email sign in')),
                    const SizedBox(height: 8),
                    FButton(variant: .ghost, onPress: () => hub.run(account.signInAnonymous), child: const Text('Anonymous id for scans')),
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
    return FScaffold(
      header: FHeader(title: Text(_title)),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  key: const Key('ob-steps'),
                  children: [
                    for (var i = 0; i < 4; i++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.only(right: 6),
                          color: i <= step ? SnapTokens.fasting : SnapTokens.hairline,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(_body, style: const TextStyle(fontSize: 15, height: 1.4)),
                const SizedBox(height: 20),
                ..._controls(),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    if (step > 0) ...[
                      Expanded(child: FButton(variant: .outline, onPress: () => setState(() => step -= 1), child: const Text('Back'))),
                      const SizedBox(width: 8),
                    ],
                    Expanded(child: FButton(key: const Key('ob-next'), onPress: _next, child: Text(step == 3 ? 'Start' : 'Continue'))),
                  ],
                ),
                if (step == 0) ...[
                  const SizedBox(height: 8),
                  FButton(
                    key: const Key('ob-just-start'),
                    variant: .outline,
                    onPress: () => setState(() => step = 2),
                    child: const Text('Just start'),
                  ),
                  const SizedBox(height: 4),
                  FButton(variant: .ghost, onPress: _signIn, child: const Text('Already have an account? Sign in')),
                ],
              ],
            ),
          ),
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
          const SizedBox(height: 12),
          FSwitch(value: pregnant, onChange: (v) => setState(() => pregnant = v), label: const Text('Pregnancy, fasting off')),
          const SizedBox(height: 12),
          const Text('The 14 hour cap is the eating-disorder support limit. Long fasts stay off while it is on.', style: TextStyle(color: SnapTokens.label, fontSize: 12, height: 1.35)),
          const SizedBox(height: 12),
          const Text('Experience', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final item in const [('new', 'New'), ('some', 'Some'), ('regular', 'Regular')])
                FButton(
                  variant: experience == item.$1 ? .primary : .outline,
                  onPress: () => setState(() {
                    experience = item.$1;
                    protocolId = QuizPlanner.protocolFor(item.$1);
                    if (gentleSupport && !FastingEngine.protocolAllowed(Protocol.of(protocolId), gentleSupport: true)) protocolId = '14:10';
                  }),
                  child: Text(item.$2),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Observances', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in const [('ramadan', 'Ramadan'), ('navratri', 'Navratri'), ('ekadashi', 'Ekadashi'), ('lent', 'Lent'), ('orthodox_lent', 'Orthodox Lent')])
                FButton(
                  variant: observances.contains(item.$1) ? .primary : .outline,
                  onPress: () => setState(() => observances.contains(item.$1) ? observances.remove(item.$1) : observances.add(item.$1)),
                  child: Text(item.$2),
                ),
            ],
          ),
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
          const SizedBox(height: 8),
          const Text('Wake and main meal', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final hour in [5, 6, 7, 8, 9])
                FButton(
                  variant: wakeHour == hour ? .primary : .outline,
                  onPress: () => setState(() {
                    wakeHour = hour;
                    eatingStartMinute = QuizPlanner.eatingStart(experience: experience, mainMeal: mainMeal, wakeMinute: hour * 60);
                  }),
                  child: Text('$hour:00'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final meal in const ['breakfast', 'lunch', 'dinner'])
                FButton(
                  variant: mainMeal == meal ? .primary : .outline,
                  onPress: () => setState(() {
                    mainMeal = meal;
                    eatingStartMinute = QuizPlanner.eatingStart(experience: experience, mainMeal: meal, wakeMinute: wakeHour * 60);
                  }),
                  child: Text(meal),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Cuisine', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in CuisineDb.cuisines)
                FButton(
                  variant: cuisineId == id ? .primary : .outline,
                  onPress: () => setState(() => cuisineId = id),
                  child: Text(CuisineDb.labels[id] ?? id),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Food preferences', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final pref in const ['vegetarian', 'vegan', 'jain', 'halal', 'no_pork', 'no_beef', 'no_alcohol', 'no_egg'])
                FButton(
                  variant: foodPrefs.contains(pref) ? .primary : .outline,
                  onPress: () => setState(() => foodPrefs.contains(pref) ? foodPrefs.remove(pref) : foodPrefs.add(pref)),
                  child: Text(pref.replaceAll('_', ' ')),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Places', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final country in const ['AE', 'SA', 'US', 'GB', 'DE', 'FR', 'ES', 'BR', 'MX', 'TR', 'ID', 'IN', 'JP', 'PK', 'EG', 'CN', 'MY', 'RU'])
                FButton(
                  variant: regions.any((r) => r == country || r.startsWith('$country/')) ? .primary : .outline,
                  onPress: () => setState(() {
                    if (regions.contains(country)) {
                      regions.remove(country);
                    } else {
                      regions.add(country);
                    }
                  }),
                  child: Text(country),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Protocol', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final protocol in Protocol.all)
                FButton(
                  variant: protocolId == protocol.id ? .primary : .outline,
                  onPress: FastingEngine.protocolAllowed(protocol, gentleSupport: gentleSupport) ? () => setState(() => protocolId = protocol.id) : null,
                  child: Text(protocol.label),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              FButton(variant: .outline, onPress: () => setState(() => eatingStartMinute = (eatingStartMinute - 60 + 1440) % 1440), child: const Text('−1 h')),
              const SizedBox(width: 8),
              Text('Eating window ${eatingStartMinute ~/ 60}:${(eatingStartMinute % 60).toString().padLeft(2, '0')}', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(width: 8),
              FButton(variant: .outline, onPress: () => setState(() => eatingStartMinute = (eatingStartMinute + 60) % 1440), child: const Text('+1 h')),
            ],
          ),
          const SizedBox(height: 12),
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
      activity: switch (activity) {
        'sedentary' => Activity.sedentary,
        'moderate' => Activity.moderate,
        'active' => Activity.active,
        'very' => Activity.veryActive,
        _ => Activity.light,
      },
    );
    if (!profile.valid) return 'Enter a realistic weight, height, and age.';
    if (gentle) return 'Targets stay hidden in gentle mode.';
    final t = TargetCalculator.compute(profile);
    return '${t.calories} kcal · P ${t.proteinG} g · C ${t.carbsG} g · F ${t.fatG} g';
  }
}
