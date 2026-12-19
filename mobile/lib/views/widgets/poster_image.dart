import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// Poster with disk caching (so posters still show offline) and a generated
/// gradient placeholder with the title's initials when there is no image.
class PosterImage extends StatelessWidget {
  const PosterImage({super.key, required this.url, required this.title, this.width = 64, this.radius = 14});

  final String? url;
  final String title;
  final double width;
  final double radius;

  double get height => width * 1.45;

  @override
  Widget build(BuildContext context) {
    final placeholder = _Placeholder(title: title, width: width, height: height);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: (url == null || url!.isEmpty)
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 250),
                placeholder: (_, _) => placeholder,
                errorWidget: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title, required this.width, required this.height});
  final String title;
  final double width;
  final double height;

  static const _palettes = [
    [Color(0xFF5B3FD9), Color(0xFFB197FC)],
    [Color(0xFF1864AB), Color(0xFF74C0FC)],
    [Color(0xFFD9480F), Color(0xFFFFB547)],
    [Color(0xFF087F5B), Color(0xFF63E6BE)],
    [Color(0xFFA61E4D), Color(0xFFF783AC)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _palettes[title.hashCode.abs() % _palettes.length];
    final words = title.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = words.take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      decoration: BoxDecoration(gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight)),
      alignment: Alignment.center,
      child: Text(initials.isEmpty ? '?' : initials,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: width * 0.32)),
    );
  }
}
