import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';

/// Custom component: animated 7-day bar chart (minutes watched per day) with a
/// dashed daily-goal line, drawn with a [CustomPainter]. Tapping a bar shows
/// its exact value.
class WeeklyBarChart extends StatefulWidget {
  const WeeklyBarChart({super.key, required this.minutes, required this.goalMinutes, this.height = 150});

  /// Oldest day first, today last.
  final List<int> minutes;
  final int goalMinutes;
  final double height;

  @override
  State<WeeklyBarChart> createState() => _WeeklyBarChartState();
}

class _WeeklyBarChartState extends State<WeeklyBarChart> {
  int? _selected;

  List<String> get _labels {
    final today = DateTime.now();
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return List.generate(7, (i) => letters[today.subtract(Duration(days: 6 - i)).weekday - 1]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = widget.minutes.fold(0, (a, b) => a + b);
    return Semantics(
      label: 'Minutes watched in the last 7 days, total ${Fmt.minutes(total)}',
      child: Column(children: [
        SizedBox(
          height: 22,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _selected == null
                  ? 'Daily goal ${Fmt.minutes(widget.goalMinutes)}'
                  : '${_labels[_selected!]}: ${Fmt.minutes(widget.minutes[_selected!])}',
              key: ValueKey(_selected),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ),
        LayoutBuilder(builder: (context, c) {
          return GestureDetector(
            onTapDown: (d) {
              final i = (d.localPosition.dx / (c.maxWidth / 7)).floor().clamp(0, 6);
              setState(() => _selected = _selected == i ? null : i);
            },
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => CustomPaint(
                size: Size(c.maxWidth, widget.height),
                painter: _BarPainter(
                  values: widget.minutes,
                  goal: widget.goalMinutes,
                  labels: _labels,
                  t: t,
                  selected: _selected,
                  bar: scheme.primary,
                  barMuted: scheme.primary.withValues(alpha: 0.35),
                  goalColor: const Color(0xFFFFB547),
                  text: scheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }),
      ]),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.values,
    required this.goal,
    required this.labels,
    required this.t,
    required this.selected,
    required this.bar,
    required this.barMuted,
    required this.goalColor,
    required this.text,
  });

  final List<int> values;
  final int goal;
  final List<String> labels;
  final double t;
  final int? selected;
  final Color bar, barMuted, goalColor, text;

  @override
  void paint(Canvas canvas, Size size) {
    const labelH = 20.0;
    final chartH = size.height - labelH;
    final maxV = math.max(goal, values.fold<int>(1, math.max)).toDouble() * 1.15;
    final slot = size.width / 7;
    final barW = math.min(26.0, slot * 0.55);

    for (var i = 0; i < 7; i++) {
      final v = values[i];
      final h = (v / maxV) * chartH * t;
      final x = slot * i + (slot - barW) / 2;
      final metGoal = v >= goal && v > 0;
      final r = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, chartH - math.max(h, v > 0 ? 4 : 2), barW, math.max(h, v > 0 ? 4 : 2)),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      );
      final paint = Paint()..color = (selected == null || selected == i) ? (metGoal ? bar : barMuted) : barMuted.withValues(alpha: 0.2);
      if (i == 6) {
        paint.shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [bar, const Color(0xFFB197FC)],
        ).createShader(r.outerRect);
      }
      canvas.drawRRect(r, paint);

      final tp = TextPainter(
        text: TextSpan(
            text: labels[i],
            style: TextStyle(color: text, fontSize: 12, fontWeight: i == 6 ? FontWeight.w800 : FontWeight.w500)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(slot * i + (slot - tp.width) / 2, chartH + 4));
    }

    // Dashed goal line
    final gy = chartH - (goal / maxV) * chartH;
    final dash = Paint()
      ..color = goalColor
      ..strokeWidth = 1.6;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, gy), Offset(math.min(x + 5, size.width), gy), dash);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.t != t || old.selected != selected || old.values != values || old.goal != goal || old.bar != bar;
}
