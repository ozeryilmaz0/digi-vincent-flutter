import 'package:material_ui/material_ui.dart';

/// Warm "sunflower to earth" palette inspired by Van Gogh.
class Palette {
  static const sunflower = Color(0xFFF7C873);
  static const orange = Color(0xFFE07B39);
  static const brown = Color(0xFF6B3E26);
  static const darkBrown = Color(0xFF3E2216);
  static const cream = Color(0xFFFFF6E5);
  static const night = Color(0xFF1F3A68);
  static const recording = Color(0xFFD32F2F);

  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [sunflower, orange, brown],
    stops: [0.0, 0.45, 1.0],
  );
}

/// Android maps "serif" to Noto Serif, so no font download is needed.
const serif = 'serif';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.orange,
    primary: Palette.brown,
    secondary: Palette.orange,
    surface: Palette.cream,
  );
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: Palette.brown,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.92),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
