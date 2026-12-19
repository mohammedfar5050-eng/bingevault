import 'package:material_ui/material_ui.dart';

import '../widgets/brand_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Color(0xFF14112B),
        body: Center(child: BrandLogo(size: 84, light: true)),
      );
}
