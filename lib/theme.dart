import 'package:material_ui/material_ui.dart';

/// Design tokens: a deep ink background with champagne-gold accents.
abstract final class Palette {
  static const background = Color(0xFF0A0C11);
  static const backgroundLift = Color(0xFF141824);
  static const surface = Color(0xFF181C27);
  static const surfaceHigh = Color(0xFF1F2431);
  static const keyDigit = Color(0xFF1B2030);
  static const keyFunction = Color(0xFF2A3042);
  static const keyOperator = Color(0xFF2B2619);
  static const stroke = Color(0x14FFFFFF);
  static const strokeStrong = Color(0x26FFFFFF);
  static const text = Color(0xFFF3F4F8);
  static const textMuted = Color(0xFF8C93A8);
  static const textFaint = Color(0xFF5B6277);
  static const gold = Color(0xFFE9C987);
  static const goldDeep = Color(0xFFC79A4B);
  static const success = Color(0xFF5FD3A0);
  static const danger = Color(0xFFFF7A86);

  static const goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF3DBA2), goldDeep],
  );
}

TextStyle inter({
  double size = 16,
  int weight = 400,
  Color color = Palette.text,
  double? letterSpacing,
  double? height,
  List<FontFeature>? features,
}) {
  return TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    fontVariations: [FontVariation('wght', weight.toDouble())],
    color: color,
    letterSpacing: letterSpacing,
    height: height,
    fontFeatures: features ?? const [FontFeature.tabularFigures()],
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.gold,
    brightness: Brightness.dark,
  ).copyWith(
    surface: Palette.surface,
    primary: Palette.gold,
    onPrimary: const Color(0xFF1B1405),
    error: Palette.danger,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.background,
    fontFamily: 'Inter',
    splashFactory: NoSplash.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Palette.gold,
      selectionColor: Color(0x55E9C987),
      selectionHandleColor: Palette.gold,
    ),
  );
}
