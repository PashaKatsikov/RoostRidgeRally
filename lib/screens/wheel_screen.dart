import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_assets.dart';
import '../core/game_state.dart';
import '../ui/dialogs.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class WheelScreen extends StatefulWidget {
  const WheelScreen({super.key});

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Animation<double> _rotation = const AlwaysStoppedAnimation(0);
  double _angle = 0;
  bool _spinning = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _onSpinComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  WheelSpinResult? _pending;

  void _spin() {
    if (_spinning || !game.canSpinToday) return;
    final WheelSpinResult result = game.spinWheel();
    _pending = result;
    final int n = kWheelSegments.length;
    final double seg = 2 * math.pi / n;
    final double center = result.index * seg + seg / 2;
    final double base = -math.pi / 2 - center;
    double target = base;
    while (target < _angle + 2 * math.pi * 4) {
      target += 2 * math.pi;
    }
    setState(() => _spinning = true);
    _controller.duration = const Duration(milliseconds: 3600);
    _rotation = Tween<double>(begin: _angle, end: target).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _angle = target;
    _controller.forward(from: 0);
  }

  Future<void> _onSpinComplete() async {
    setState(() => _spinning = false);
    final WheelSpinResult? result = _pending;
    _pending = null;
    if (result == null || !mounted) return;
    await showRewardDialog(
      context,
      title: 'Daily Reward!',
      reward: result.reward,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double s = context.scale;
    return GameScaffold(
      title: 'Daily Spin',
      titleIcon: Icons.casino_rounded,
      background: A.bgHorizontal,
      body: ListenableBuilder(
        listenable: game,
        builder: (context, _) {
          final bool canSpin = game.canSpinToday && !_spinning;
          return Row(
            children: [
              Expanded(flex: 6, child: _buildWheel(s)),
              SizedBox(width: 16 * s),
              Expanded(flex: 4, child: _buildSidePanel(s, canSpin)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWheel(double s) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double size =
            math.min(constraints.maxWidth, constraints.maxHeight) * 0.94;
        return Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _rotation,
                  builder: (context, _) {
                    return Transform.rotate(
                      angle: _rotation.value,
                      child: CustomPaint(
                        size: Size(size, size),
                        painter: _WheelPainter(kWheelSegments),
                      ),
                    );
                  },
                ),
                // Hub cap.
                Container(
                  width: size * 0.16,
                  height: size * 0.16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppGradients.goldButton,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(color: Color(0x55000000), blurRadius: 6),
                    ],
                  ),
                  child: Icon(Icons.egg_alt_rounded,
                      color: AppColors.primaryDeep, size: size * 0.08),
                ),
                // Pointer at the top.
                Positioned(
                  top: -2,
                  child: SizedBox(
                    width: 34,
                    height: 30,
                    child: CustomPaint(painter: _PointerPainter()),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSidePanel(double s, bool canSpin) {
    return GamePanel(
      padding: EdgeInsets.all(16 * s),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.card_giftcard_rounded, color: AppColors.primary, size: 44 * s),
          SizedBox(height: 10 * s),
          Text('Free Daily Spin',
              textAlign: TextAlign.center,
              style: fredoka(20 * s, weight: 700, color: AppColors.ink)),
          SizedBox(height: 6 * s),
          Text(
            game.canSpinToday
                ? 'Spin the wheel for grain, coins or golden eggs!'
                : 'You already spun today.\nCome back tomorrow!',
            textAlign: TextAlign.center,
            style: fredoka(14 * s, weight: 400, color: AppColors.inkSoft),
          ),
          SizedBox(height: 16 * s),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: game.canSpinToday ? 'SPIN' : 'Spun Today',
              icon: Icons.casino_rounded,
              gradient: AppGradients.greenButton,
              enabled: canSpin,
              height: 56,
              fontSize: 20,
              onTap: _spin,
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.segments);
  final List<WheelSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2;
    final int n = segments.length;
    final double seg = 2 * math.pi / n;

    final Paint ring = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.06;

    for (int i = 0; i < n; i++) {
      final double start = i * seg;
      final Paint wedge = Paint()..color = segments[i].color;
      final Path path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(Rect.fromCircle(center: center, radius: radius), start, seg, false)
        ..close();
      canvas.drawPath(path, wedge);

      // Divider line.
      final Paint divider = Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..strokeWidth = 2;
      final Offset edge = center +
          Offset(math.cos(start) * radius, math.sin(start) * radius);
      canvas.drawLine(center, edge, divider);

      // Segment label.
      final double mid = start + seg / 2;
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: segments[i].label,
          style: fredoka(radius * 0.11,
              weight: 700,
              color: Colors.white,
              shadows: const [Shadow(color: Color(0x66000000), blurRadius: 2)]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(mid);
      canvas.translate(radius * 0.55, 0);
      canvas.rotate(math.pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    canvas.drawCircle(center, radius - ring.strokeWidth / 2, ring);
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => false;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()..color = AppColors.primaryDeep;
    final Paint border = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final Path path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, p);
    canvas.drawPath(path, border);
  }

  @override
  bool shouldRepaint(covariant _PointerPainter oldDelegate) => false;
}
