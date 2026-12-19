import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Custom component: interactive 1–5 star rating input.
/// Tap a star, or drag across the row, to set the value; tapping the current
/// value again clears it. Fully accessible via semantics + increase/decrease.
class RatingBar extends StatelessWidget {
  const RatingBar({super.key, required this.value, this.onChanged, this.size = 32, this.color});

  final int? value;
  final ValueChanged<int?>? onChanged;
  final double size;
  final Color? color;

  bool get _readOnly => onChanged == null;

  int _valueAt(double dx) => (dx / size).ceil().clamp(1, 5);

  void _set(int v) {
    HapticFeedback.selectionClick();
    onChanged?.call(v);
  }

  @override
  Widget build(BuildContext context) {
    final starColor = color ?? const Color(0xFFFFB547);
    final current = value ?? 0;
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < current;
        return AnimatedScale(
          scale: filled ? 1 : 0.9,
          duration: const Duration(milliseconds: 150),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: filled ? starColor : Theme.of(context).colorScheme.outline,
          ),
        );
      }),
    );
    if (_readOnly) {
      return Semantics(label: current == 0 ? 'Not rated' : 'Rated $current of 5', child: ExcludeSemantics(child: row));
    }
    return Semantics(
      label: 'Rating',
      value: current == 0 ? 'not rated' : '$current of 5 stars',
      increasedValue: current < 5 ? '${current + 1} of 5 stars' : null,
      decreasedValue: current > 1 ? '${current - 1} of 5 stars' : null,
      onIncrease: current < 5 ? () => _set(current + 1) : null,
      onDecrease: current > 1 ? () => _set(current - 1) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final v = _valueAt(d.localPosition.dx);
          if (v == value) {
            onChanged?.call(null);
          } else {
            _set(v);
          }
        },
        onHorizontalDragUpdate: (d) {
          final v = _valueAt(d.localPosition.dx);
          if (v != value) _set(v);
        },
        child: ExcludeSemantics(child: row),
      ),
    );
  }
}
