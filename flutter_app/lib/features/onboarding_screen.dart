import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/diet.dart';
import '../domain/platform_guidance.dart';
import '../platform/haptics.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/diet_picker.dart';
import 'me_hub.dart';

/// First run is welcome, an optional quiet-mode screen, and the acknowledgement.
/// Body, the meal that stays put, and the window are asked later.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _steps = 3;

  var step = 0;
  var faith = false;
  var gentle = false;
  var gentleSupport = false;
  var ack = false;
  var pregnant = false;
  var diet = '';
  final page = PageController();

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    gentle = settings.gentle;
    faith = settings.faith;
    gentleSupport = settings.gentleSupport;
    pregnant = settings.pregnant;
  }

  @override
  void dispose() {
    page.dispose();
    super.dispose();
  }

  void _go(int next) {
    final clamped = next.clamp(0, _steps - 1);
    unawaited(SnapHaptics.selection(context, enabled: ref.read(settingsProvider).haptics));
    setState(() => step = clamped);
    if (HapticsService.reduceMotionOf(context)) {
      page.jumpToPage(clamped);
      return;
    }
    page.animateToPage(clamped, duration: SnapMotion.medium, curve: SnapMotion.standard);
  }

  void _next() {
    if (step == 2 && !ack) return;
    if (step < _steps - 1) {
      _go(step + 1);
      return;
    }
    unawaited(_finish());
  }

  /// Stores the acknowledgement and any quiet modes. It does not invent a body.
  Future<void> _finish() async {
    final current = ref.read(settingsProvider);
    await ref.read(settingsProvider.notifier).update(current.copyWith(
          onboarded: true,
          healthAck: true,
          faith: faith,
          gentle: gentle,
          gentleSupport: gentleSupport,
          pregnant: pregnant,
          clearBody: true,
          bodyKnown: false,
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
                  const SizedBox(height: SnapSpace.s2),
                  const Text(PlatformGuidance.onboardingSignInMissing, style: SnapType.body),
                ],
                const SizedBox(height: SnapSpace.s2),
                FButton(variant: .outline, onPress: hub.google, child: const Text('Continue with Google')),
                if (account.configured) ...[
                  const SizedBox(height: SnapSpace.s2),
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
    final blocked = step == 2 && !ack;
    final colors = SnapColors.of(context);
    return FScaffold(
      header: FHeader(title: Text(_title, style: SnapType.sectionTitle)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(SnapSpace.s5, SnapSpace.s2, SnapSpace.s5, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Step ${step + 1} of $_steps', style: SnapType.caption.copyWith(color: colors.label)),
                const SizedBox(height: SnapSpace.s2),
                Row(
                  key: const Key('ob-steps'),
                  children: [
                    for (var i = 0; i < _steps; i++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.only(right: 4),
                          color: i <= step ? SnapPalette.of(context).fasting : colors.hairline,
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
                _modes(),
                _health(),
              ],
            ),
          ),
          if (step > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(SnapSpace.s5, SnapSpace.s2, SnapSpace.s5, SnapSpace.s4),
              child: Row(
                children: [
                  Expanded(child: SnapButton(variant: .outline, onPress: () => _go(step - 1), label: 'Back')),
                  const SizedBox(width: SnapSpace.s2),
                  if (step == 1) ...[
                    Expanded(
                      child: SnapButton(key: const Key('ob-skip'), variant: .outline, onPress: () => _go(2), label: 'Skip'),
                    ),
                    const SizedBox(width: SnapSpace.s2),
                  ],
                  Expanded(
                    child: SnapButton(
                      key: const Key('ob-next'),
                      onPress: blocked ? null : _next,
                      label: step == 2 ? 'Start' : 'Continue',
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String get _title => switch (step) {
        0 => 'Welcome',
        1 => 'Your modes',
        _ => 'Health acknowledgement',
      };

  Widget _pad(List<Widget> children) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(SnapSpace.s6, SnapSpace.s2, SnapSpace.s6, SnapSpace.s6),
      children: children,
    );
  }

  Widget _welcome() {
    final colors = SnapColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final ring = (constraints.maxHeight * 0.28).clamp(112.0, 200.0);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(SnapSpace.s5, SnapSpace.s4, SnapSpace.s5, SnapSpace.s4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  WelcomeRing(size: ring),
                  const SizedBox(height: SnapSpace.s6),
                  const Text('A quiet fasting timer and a meal camera.', style: SnapType.stageTitle, textAlign: TextAlign.center),
                  const SizedBox(height: SnapSpace.s3),
                  Text(
                    'The window, a fixed meal, and body details can wait.',
                    style: SnapType.body.copyWith(color: colors.label),
                    textAlign: TextAlign.center,
                    key: const Key('ob-welcome-line'),
                  ),
                  const SizedBox(height: SnapSpace.s5),
                  if (step == 0) ...[
                    SnapButton(key: const Key('ob-next'), onPress: _next, label: 'Continue'),
                    const SizedBox(height: SnapSpace.s2),
                    TapTarget(
                      key: const Key('ob-just-start'),
                      onTap: () => _go(2),
                      child: Center(child: Text('Just start', style: SnapType.body.copyWith(color: colors.label))),
                    ),
                    TapTarget(
                      key: const Key('ob-sign-in'),
                      onTap: _signIn,
                      child: Center(child: Text('Sign in', style: SnapType.body.copyWith(color: colors.label))),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _modes() {
    return _pad([
      const Text('Choose what should stay quiet. You can skip this.', style: SnapType.body),
      const SizedBox(height: SnapSpace.s3),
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
    ]);
  }

  Widget _health() {
    return _pad([
      const Text('Fasting is not right for everyone. This acknowledgement is required before the app opens.', style: SnapType.body),
      const SizedBox(height: SnapSpace.s4),
      FSwitch(
        key: const Key('ob-ack'),
        value: ack,
        onChange: (value) => setState(() => ack = value),
        label: const Text('I understand this is not medical advice'),
      ),
      const SizedBox(height: SnapSpace.s3),
      const Text(PlatformGuidance.onboardingHealth, style: SnapType.body),
    ]);
  }
}

/// A palette ring with no clock and no stage names.
class WelcomeRing extends StatelessWidget {
  const WelcomeRing({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        key: const Key('ob-hero'),
        painter: _WelcomeRingPainter(fasting: palette.fasting, meal: palette.companion),
      ),
    );
  }
}

class _WelcomeRingPainter extends CustomPainter {
  _WelcomeRingPainter({required this.fasting, required this.meal});

  final Color fasting;
  final Color meal;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.08;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [fasting, meal, fasting],
      ).createShader(rect);
    canvas.drawArc(rect.deflate(stroke), -1.2, 5.2, false, paint);
  }

  @override
  bool shouldRepaint(_WelcomeRingPainter oldDelegate) => oldDelegate.fasting != fasting || oldDelegate.meal != meal;
}
