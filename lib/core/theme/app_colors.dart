import 'package:flutter/material.dart';

/// Paleta cromática completa para un tema visual de la aplicación.
class AppPalette {
  final String id;
  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceGlass;
  final Color topBarSurface;
  final Color surfaceGlassLight;
  final Color glassBorder;
  final Color cyanAccent;
  final Color onAccent;
  final Color mintGreen;
  final Color amberWarning;
  final Color redError;
  final Color guideViolet;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  const AppPalette({
    required this.id,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceGlass,
    required this.topBarSurface,
    required this.surfaceGlassLight,
    required this.glassBorder,
    required this.cyanAccent,
    required this.onAccent,
    required this.mintGreen,
    required this.amberWarning,
    required this.redError,
    required this.guideViolet,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
  });

  /// Paleta oscura original (azul noche con acentos cian y menta).
  static const AppPalette darkNeon = AppPalette(
    id: AppColors.themeDarkNeon,
    brightness: Brightness.dark,
    background: Color(0xFF0B1020),
    surface: Color(0xFF141B2E),
    surfaceGlass: Color(0xB3141B2E),
    topBarSurface: Color(0xF2121727),
    surfaceGlassLight: Color(0x33FFFFFF),
    glassBorder: Color(0x26FFFFFF),
    cyanAccent: Color(0xFF3DD9EB),
    onAccent: Color(0xFF041019),
    mintGreen: Color(0xFF2EE59D),
    amberWarning: Color(0xFFFFC233),
    redError: Color(0xFFFF5C6C),
    guideViolet: Color(0xFF8B6CFF),
    textPrimary: Color(0xFFF4F6FB),
    textSecondary: Color(0xFFA7B1C6),
    textMuted: Color(0xFF6B7690),
  );

  /// Paleta clara Blanco con Verde (superficies blancas y acentos esmeralda).
  static const AppPalette whiteGreen = AppPalette(
    id: AppColors.themeWhiteGreen,
    brightness: Brightness.light,
    background: Color(0xFFF3F8F5),
    surface: Color(0xFFFFFFFF),
    surfaceGlass: Color(0xF0FFFFFF),
    topBarSurface: Color(0xF5FFFFFF),
    surfaceGlassLight: Color(0x140E8F55),
    glassBorder: Color(0x290E6B40),
    cyanAccent: Color(0xFF0E8F55),
    onAccent: Color(0xFFFFFFFF),
    mintGreen: Color(0xFF16A34A),
    amberWarning: Color(0xFFD97706),
    redError: Color(0xFFDC2626),
    guideViolet: Color(0xFF0D9488),
    textPrimary: Color(0xFF0F291E),
    textSecondary: Color(0xFF3D6151),
    textMuted: Color(0xFF6E8B7E),
  );
}

/// Acceso centralizado a los colores activos del tema seleccionado.
class AppColors {
  AppColors._();

  static const String themeDarkNeon = 'dark_neon';
  static const String themeWhiteGreen = 'white_green';
  static const String defaultThemeId = themeDarkNeon;
  static const List<String> validThemeIds = [
    themeDarkNeon,
    themeWhiteGreen,
  ];

  static AppPalette _current = AppPalette.darkNeon;

  static AppPalette get palette => _current;
  static String get activeThemeId => _current.id;
  static bool get isLight => _current.brightness == Brightness.light;

  /// Normaliza un identificador de tema desconocido al valor por defecto.
  static String sanitizeThemeId(String? raw) {
    if (raw == themeWhiteGreen) return themeWhiteGreen;
    return themeDarkNeon;
  }

  /// Etiqueta legible en español para mostrar en selectores de interfaz.
  static String labelForTheme(String id) {
    switch (sanitizeThemeId(id)) {
      case themeWhiteGreen:
        return 'Blanco con Verde';
      case themeDarkNeon:
      default:
        return 'Oscuro Cian';
    }
  }

  /// Cambia la paleta global activa según [themeId].
  static void setActiveTheme(String? themeId) {
    final clean = sanitizeThemeId(themeId);
    _current =
        clean == themeWhiteGreen ? AppPalette.whiteGreen : AppPalette.darkNeon;
  }

  static Color get background => _current.background;
  static Color get surface => _current.surface;
  static Color get surfaceGlass => _current.surfaceGlass;
  static Color get topBarSurface => _current.topBarSurface;
  static Color get surfaceGlassLight => _current.surfaceGlassLight;
  static Color get glassBorder => _current.glassBorder;

  static Color get cyanAccent => _current.cyanAccent;
  static Color get onAccent => _current.onAccent;
  static Color get mintGreen => _current.mintGreen;
  static Color get amberWarning => _current.amberWarning;
  static Color get redError => _current.redError;
  static Color get guideViolet => _current.guideViolet;

  static Color get textPrimary => _current.textPrimary;
  static Color get textSecondary => _current.textSecondary;
  static Color get textMuted => _current.textMuted;
}
