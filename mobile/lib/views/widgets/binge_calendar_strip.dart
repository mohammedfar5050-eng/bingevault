import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/binge_calculator.dart';

/// Custom component: a horizontally scrolling 21-day calendar that highlights
/// the binge days of a plan and flags the projected finish day with a trophy.
class BingeCalendarStrip extends StatelessWidget {
  const BingeCalendarStrip({super.key, required this.projection, this.days = 21});

  final BingeProjection projection;
  final int days;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduled = projection.scheduledDays.toSet();
    final finish = projection.finishDate;

    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final d = DateTime(today.year, today.month, today.day + i);
          final isBinge = scheduled.contains(d);
          final isFinish = finish != null && d == finish;
          final bg = isFinish
              ? const Color(0xFFFFB547)
              : isBinge
                  ? scheme.primary
                  : scheme.surfaceContainerHighest.withValues(alpha: 0.5);
          final fg = isFinish ? const Color(0xFF14112B) : isBinge ? scheme.onPrimary : scheme.onSurfaceVariant;
          return Semantics(
            label: '${DateFormat('EEEE d MMMM').format(d)}${isFinish ? ', finish day' : isBinge ? ', binge day' : ''}',
            child: Container(
              width: 46,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                border: i == 0 ? Border.all(color: scheme.primary, width: 2) : null,
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(DateFormat('E').format(d).substring(0, 2),
                    style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text('${d.day}', style: TextStyle(color: fg, fontSize: 17, fontWeight: FontWeight.w800)),
                if (isFinish)
                  Icon(Icons.emoji_events_rounded, size: 14, color: fg)
                else if (isBinge)
                  Icon(Icons.local_movies_rounded, size: 12, color: fg)
                else
                  const SizedBox(height: 12),
              ]),
            ),
          );
        },
      ),
    );
  }
}
