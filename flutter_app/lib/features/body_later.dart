import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/platform_guidance.dart';
import '../domain/targets.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import 'me_pages.dart';

/// Weight, height, and age, asked only when someone wants a calorie guide.
class BodyLaterPage extends ConsumerStatefulWidget {
  const BodyLaterPage({super.key});

  @override
  ConsumerState<BodyLaterPage> createState() => _BodyLaterPageState();
}

class _BodyLaterPageState extends ConsumerState<BodyLaterPage> {
  final weight = TextEditingController();
  final height = TextEditingController();
  final age = TextEditingController();
  String? sex;
  var goal = 'maintain';
  var activity = 'light';
  var notice = '';

  @override
  void dispose() {
    weight.dispose();
    height.dispose();
    age.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final colors = SnapColors.of(context);
    final gentle = settings.hideNumbers;
    return MePage(
      title: 'Body details',
      children: [
        Text(PlatformGuidance.onboardingSkipBody, style: SnapType.body.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s2),
        Text(
          'They stay on this phone. Leave them blank and nothing is stored.',
          style: SnapType.caption.copyWith(color: colors.label),
        ),
        if (settings.hasBody && !gentle) ...[
          const SizedBox(height: SnapSpace.s3),
          Text(
            'A guide is saved. ${settings.calorieTarget} kcal.',
            style: SnapType.figures(SnapType.body),
          ),
        ],
        if (settings.hasBody && gentle) ...[
          const SizedBox(height: SnapSpace.s3),
          const Text('A guide is saved. The figures stay tucked away.', style: SnapType.body),
        ],
        const SizedBox(height: SnapSpace.s4),
        FTextField(
          key: const Key('body-weight'),
          control: .managed(controller: weight),
          label: const Text('Weight, kg'),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: SnapSpace.s3),
        FTextField(
          key: const Key('body-height'),
          control: .managed(controller: height),
          label: const Text('Height, cm'),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: SnapSpace.s3),
        FTextField(
          key: const Key('body-age'),
          control: .managed(controller: age),
          label: const Text('Age'),
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: SnapSpace.s4),
        Text('Body', style: SnapType.label.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            PillButton(key: const Key('body-woman'), label: 'Woman', selected: sex == 'female', onPress: () => setState(() => sex = 'female')),
            PillButton(key: const Key('body-man'), label: 'Man', selected: sex == 'male', onPress: () => setState(() => sex = 'male')),
          ],
        ),
        const SizedBox(height: SnapSpace.s3),
        Text('Days', style: SnapType.label.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            PillButton(label: 'Restful', selected: activity == 'sedentary', onPress: () => setState(() => activity = 'sedentary')),
            PillButton(label: 'Light', selected: activity == 'light', onPress: () => setState(() => activity = 'light')),
            PillButton(label: 'Active', selected: activity == 'active', onPress: () => setState(() => activity = 'active')),
          ],
        ),
        const SizedBox(height: SnapSpace.s3),
        Text('Aim', style: SnapType.label.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            PillButton(label: 'Lose a little', selected: goal == 'lose', onPress: () => setState(() => goal = 'lose')),
            PillButton(label: 'Stay steady', selected: goal == 'maintain', onPress: () => setState(() => goal = 'maintain')),
            PillButton(label: 'Gain a little', selected: goal == 'gain', onPress: () => setState(() => goal = 'gain')),
          ],
        ),
        if (notice.isNotEmpty) ...[
          const SizedBox(height: SnapSpace.s3),
          Text(notice, style: SnapType.caption.copyWith(color: colors.notice)),
        ],
        const SizedBox(height: SnapSpace.s4),
        SnapButton(key: const Key('body-save'), label: 'Save guide', onPress: _save),
        const SizedBox(height: SnapSpace.s2),
        SnapButton(
          key: const Key('body-not-now'),
          variant: .outline,
          label: 'Not now',
          onPress: () => context.pop(),
        ),
        const SizedBox(height: SnapSpace.s3),
        Text('This is a guide, not advice.', style: SnapType.caption.copyWith(color: colors.label)),
      ],
    );
  }

  Future<void> _save() async {
    final kg = double.tryParse(weight.text.trim());
    final cm = double.tryParse(height.text.trim());
    final years = int.tryParse(age.text.trim());
    if (kg == null || cm == null || years == null || sex == null) {
      setState(() => notice = PlatformGuidance.onboardingUnclearBody);
      return;
    }
    if (years < 16) {
      setState(() => notice = 'SnapFast keeps this guide for adults. Nothing was stored.');
      return;
    }
    final profile = Profile(
      weightKg: kg,
      heightCm: cm,
      age: years,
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
    if (!profile.valid) {
      setState(() => notice = PlatformGuidance.onboardingUnclearBody);
      return;
    }
    final targets = TargetCalculator.compute(profile);
    final gentle = ref.read(settingsProvider).hideNumbers;
    unawaited(SnapHaptics.light(context, enabled: ref.read(settingsProvider).haptics));
    await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
          bodyKnown: true,
          weightKg: kg,
          heightCm: cm,
          age: years,
          sex: sex,
          goal: goal,
          activity: activity,
          calorieTarget: targets.calories,
          proteinTarget: targets.proteinG,
          carbTarget: targets.carbsG,
          fatTarget: targets.fatG,
        ));
    if (!mounted) return;
    setState(() => notice = gentle ? 'Saved. The figures stay tucked away.' : 'Saved.');
  }
}
