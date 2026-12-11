import 'package:flutter/material.dart';

/// A colour theme the user can pick in Settings. All themes are dark.
class AppThemeSpec {
  final String id;
  final String name;
  final Color primary;
  final Color secondary;

  /// A darker primary, used for shading (the default student's hoodie).
  final Color shade;
  final Color background;
  final Color surface;
  final Color border;

  const AppThemeSpec({
    required this.id,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.shade,
    required this.background,
    required this.surface,
    required this.border,
  });
}

class AppThemes {
  static const purple = AppThemeSpec(
    id: 'purple',
    name: 'Purple',
    primary: Color(0xFF7C4DFF),
    secondary: Color(0xFF3E00FF),
    shade: Color(0xFF5B33D6),
    background: Color(0xFF0F0C1B),
    surface: Color(0xFF1A1628),
    border: Color(0xFF26213F),
  );
  static const ocean = AppThemeSpec(
    id: 'ocean',
    name: 'Ocean',
    primary: Color(0xFF3D8BFF),
    secondary: Color(0xFF0057D9),
    shade: Color(0xFF2563C9),
    background: Color(0xFF0B1220),
    surface: Color(0xFF152033),
    border: Color(0xFF1F2E4A),
  );
  static const forest = AppThemeSpec(
    id: 'forest',
    name: 'Forest',
    primary: Color(0xFF34C77B),
    secondary: Color(0xFF0E9F5A),
    shade: Color(0xFF23985A),
    background: Color(0xFF0B1610),
    surface: Color(0xFF14241B),
    border: Color(0xFF1F3528),
  );
  static const sunset = AppThemeSpec(
    id: 'sunset',
    name: 'Sunset',
    primary: Color(0xFFFF8A3D),
    secondary: Color(0xFFE85D04),
    shade: Color(0xFFD9672A),
    background: Color(0xFF1A0F0A),
    surface: Color(0xFF2A1A12),
    border: Color(0xFF3D2619),
  );
  static const rose = AppThemeSpec(
    id: 'rose',
    name: 'Rose',
    primary: Color(0xFFFF5C8A),
    secondary: Color(0xFFE0115F),
    shade: Color(0xFFD2416B),
    background: Color(0xFF1A0C12),
    surface: Color(0xFF2A1520),
    border: Color(0xFF3D1F2E),
  );

  static const all = [purple, ocean, forest, sunset, rose];

  static AppThemeSpec byId(String? id) => all.firstWhere((t) => t.id == id, orElse: () => purple);
}

ThemeData docentTheme([AppThemeSpec spec = AppThemes.purple]) {
  final base = ThemeData.dark();
  return base.copyWith(
    scaffoldBackgroundColor: spec.background,
    colorScheme: ColorScheme.dark(
      onPrimary: Colors.white,
      primary: spec.primary,
      secondary: spec.secondary,
      tertiary: spec.shade,
      surface: spec.surface,
      outlineVariant: spec.border,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: spec.surface,
      indicatorColor: spec.primary.withValues(alpha: 0.2),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: spec.primary),
    textTheme: base.textTheme.copyWith(
      bodyLarge: const TextStyle(color: Color(0xFFE2E1E6)),
      bodyMedium: const TextStyle(color: Color(0xFFA5A2B0)),
    ),
  );
}
