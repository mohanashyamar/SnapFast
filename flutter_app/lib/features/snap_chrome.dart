part of 'snap_screen.dart';

class _FrameTip extends StatefulWidget {
  const _FrameTip();

  @override
  State<_FrameTip> createState() => _FrameTipState();
}

class _FrameTipState extends State<_FrameTip> {
  var visible = true;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || HapticsService.reduceMotionOf(context)) return;
      timer = Timer(const Duration(milliseconds: 1400), () {
        if (mounted) setState(() => visible = false);
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: HapticsService.reduceMotionOf(context) ? Duration.zero : const Duration(milliseconds: 280),
      child: const Text('Fill the frame with the plate.', style: TextStyle(color: Color(0xFFF4F7F8), fontSize: 12)),
    );
  }
}

class _Corners extends StatelessWidget {
  const _Corners();

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(child: SizedBox(width: 260, height: 260, child: CustomPaint(painter: _CornerPainter())));
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF2F5F7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    final path = Path()
      ..moveTo(0, len)
      ..lineTo(0, 0)
      ..lineTo(len, 0)
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, len)
      ..moveTo(0, size.height - len)
      ..lineTo(0, size.height)
      ..lineTo(len, size.height)
      ..moveTo(size.width - len, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, size.height - len);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Shimmer extends StatefulWidget {
  const _Shimmer();

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 4,
            child: Align(
              alignment: Alignment(-1 + _controller.value * 2, 0),
              child: FractionallySizedBox(widthFactor: 0.4, child: ColoredBox(color: SnapTokens.meal.withValues(alpha: 0.8))),
            ),
          ),
        ),
      ),
    );
  }
}
