import 'package:material_ui/material_ui.dart';

import '../../data/models/binge_plan.dart';

/// Custom component: seven round toggles that edit a weekday bit-mask
/// (bit 0 = Monday). Includes quick presets for weekends / weekdays / daily.
class WeekdaySelector extends StatelessWidget {
  const WeekdaySelector({super.key, required this.mask, required this.onChanged});

  final int mask;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(7, (i) {
          final on = (mask >> i) & 1 == 1;
          return Semantics(
            button: true,
            toggled: on,
            label: BingePlan.dayShort[i],
            child: GestureDetector(
              onTap: () => onChanged(mask ^ (1 << i)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? scheme.primary : Colors.transparent,
                  border: Border.all(color: on ? scheme.primary : scheme.outlineVariant, width: 1.5),
                ),
                child: Text(BingePlan.dayLetters[i],
                    style: TextStyle(fontWeight: FontWeight.w700, color: on ? scheme.onPrimary : scheme.onSurfaceVariant)),
              ),
            ),
          );
        }),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final preset in const [('Weekends', 0x60), ('Weekdays', 0x1F), ('Every day', 0x7F)])
          ActionChip(
            label: Text(preset.$1),
            onPressed: () => onChanged(preset.$2),
            side: BorderSide(color: mask == preset.$2 ? scheme.primary : scheme.outlineVariant),
          ),
      ]),
    ]);
  }
}
