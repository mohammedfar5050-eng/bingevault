import 'package:material_ui/material_ui.dart';

/// BingeVault brand: "Vault Violet" (cinema night) with a "Popcorn Amber" accent.
class AppColors {
  AppColors._();
  static const violet = Color(0xFF5B3FD9);
  static const amber = Color(0xFFFFB547);
  static const night = Color(0xFF14112B);
  static const success = Color(0xFF2F9E44);
  static const danger = Color(0xFFE03131);
  static const planned = Color(0xFF4C6EF5);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.violet,
      brightness: brightness,
      secondary: AppColors.amber,
      onSecondary: AppColors.night,
    ).copyWith(
      primary: brightness == Brightness.light ? AppColors.violet : const Color(0xFFC6B8FF),
      surface: brightness == Brightness.dark ? const Color(0xFF16132A) : null,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, brightness: brightness);
    return base.copyWith(
      scaffoldBackgroundColor: brightness == Brightness.light ? const Color(0xFFF7F5FC) : const Color(0xFF0F0D1F),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: brightness == Brightness.light ? Colors.white : const Color(0xFF1D1937),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        errorMaxLines: 3,
        fillColor: brightness == Brightness.light ? Colors.white : const Color(0xFF1D1937),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(shape: const StadiumBorder()),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStatePropertyAll(base.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
