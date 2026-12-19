import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Custom component: "– 12 / 38 +" stepper for episode progress with an
/// animated counter. Buttons disable themselves at the bounds.
class EpisodeStepper extends StatelessWidget {
  const EpisodeStepper({super.key, required this.value, required this.max, required this.onChanged});

  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget button(IconData icon, int delta, String label) {
      final enabled = (value + delta) >= 0 && (value + delta) <= max;
      return IconButton.filledTonal(
        tooltip: label,
        onPressed: enabled
            ? () {
                HapticFeedback.lightImpact();
                onChanged(value + delta);
              }
            : null,
        icon: Icon(icon),
      );
    }

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(40)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        button(Icons.remove_rounded, -1, 'One episode less'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text('$value',
                  key: ValueKey(value),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            ),
            Text(' / $max', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant)),
          ]),
        ),
        button(Icons.add_rounded, 1, 'Watched one more episode'),
      ]),
    );
  }
}
