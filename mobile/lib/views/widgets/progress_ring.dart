import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Custom component: an animated circular progress ring drawn with a
/// [CustomPainter] (gradient arc, rounded caps, track, centre label).
/// Used for episode progress on cards, the detail screen and the dashboard.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 56,
    this.strokeWidth = 6,
    this.center,
    this.colors,
    this.semanticsLabel,
  });

  final double progress; // 0..1
  final double size;
  final double strokeWidth;
  final Widget? center;
  final List<Color>? colors;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = progress.isNaN ? 0.0 : progress.clamp(0.0, 1.0);
    return Semantics(
      label: semanticsLabel ?? 'Progress',
      value: '${(value * 100).round()} percent',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(
            progress: v,
            strokeWidth: strokeWidth,
            track: scheme.surfaceContainerHighest,
            colors: colors ?? [scheme.primary, const Color(0xFFB197FC), const Color(0xFFFFB547)],
          ),
          child: SizedBox.square(
            dimension: size,
            child: Center(
              child: center ??
                  Text('${(value * 100).round()}%',
                      style: TextStyle(fontSize: size * 0.24, fontWeight: FontWeight.w700, color: scheme.onSurface)),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.strokeWidth, required this.track, required this.colors});

  final double progress;
  final double strokeWidth;
  final Color track;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arcRect, 0, 2 * math.pi, false, base..color = track);
    if (progress <= 0) return;

    final sweep = 2 * math.pi * progress;
    final shader = SweepGradient(
      startAngle: 0,
      endAngle: 2 * math.pi,
      colors: colors,
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(rect);
    canvas.drawArc(arcRect, -math.pi / 2, sweep, false, base..shader = shader);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.strokeWidth != strokeWidth;
}
