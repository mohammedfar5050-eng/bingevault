import 'package:material_ui/material_ui.dart';

import '../../data/models/watch_session.dart';

/// Custom component: emoji mood selector for watch sessions.
/// Selecting the current mood again clears the selection.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.value, required this.onChanged});

  final Mood? value;
  final ValueChanged<Mood?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final mood in Mood.values)
          Semantics(
            button: true,
            selected: mood == value,
            label: mood.label,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onChanged(mood == value ? null : mood),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: mood == value ? scheme.primaryContainer : scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: mood == value ? scheme.primary : Colors.transparent, width: 1.5),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(mood.emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 6),
                  Text(mood.label,
                      style: TextStyle(
                          fontWeight: mood == value ? FontWeight.w700 : FontWeight.w500,
                          color: mood == value ? scheme.onPrimaryContainer : scheme.onSurface)),
                ]),
              ),
            ),
          ),
      ],
    );
  }
}
