import 'package:material_ui/material_ui.dart';

/// App mark: a vault door with a play symbol, drawn in code (no image asset).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 64, this.light = false, this.showName = true});
  final double size;
  final bool light;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final textColor = light ? Colors.white : Theme.of(context).colorScheme.onSurface;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: const LinearGradient(
            colors: [Color(0xFF5B3FD9), Color(0xFF8C6CFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [BoxShadow(color: const Color(0xFF5B3FD9).withValues(alpha: 0.4), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: size * 0.62,
            height: size * 0.62,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: size * 0.05)),
          ),
          Icon(Icons.play_arrow_rounded, color: const Color(0xFFFFB547), size: size * 0.42),
        ]),
      ),
      if (showName) ...[
        SizedBox(height: size * 0.22),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: 'Binge', style: TextStyle(color: textColor)),
            const TextSpan(text: 'Vault', style: TextStyle(color: Color(0xFFFFB547))),
          ]),
          style: TextStyle(fontSize: size * 0.36, fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
      ],
    ]);
  }
}
