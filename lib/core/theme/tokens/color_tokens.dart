import 'package:material_ui/material_ui.dart';

/// Raw color values for both themes. Widgets never read these directly;
/// they go through [AihubiPalette] so light and dark stay in sync.
abstract final class ColorTokens {
  // Brand: "Oxide", a burnt clay orange. Accent: "Verdigris", used only for
  // functional states (ready, focus, success).
  static const oxideDark = Color(0xFFD9673E);
  static const oxideLight = Color(0xFFB24A23);
  static const verdigrisDark = Color(0xFF4FA595);
  static const verdigrisLight = Color(0xFF2B7466);

  // Dark neutrals (warm graphite, never pure black).
  static const graphite900 = Color(0xFF17161A);
  static const graphite800 = Color(0xFF1F1E23);
  static const graphite700 = Color(0xFF28262D);
  static const graphite600 = Color(0xFF36343C);
  static const graphite500 = Color(0xFF4A4751);
  static const bone100 = Color(0xFFEDE8E0);
  static const bone300 = Color(0xFFB3ADA4);
  static const bone500 = Color(0xFF8E887F);

  // Light neutrals (paper, never pure white).
  static const paper100 = Color(0xFFF3EEE5);
  static const paper50 = Color(0xFFFAF6EF);
  static const paper0 = Color(0xFFFFFCF6);
  static const paper300 = Color(0xFFDCD3C5);
  static const paper400 = Color(0xFFC5BAA9);
  static const ink900 = Color(0xFF1E1C1F);
  static const ink700 = Color(0xFF55504A);
  static const ink500 = Color(0xFF6E685F);

  // Text drawn on top of brand / accent fills.
  static const onOxideDark = Color(0xFF1A1210);
  static const onOxideLight = Color(0xFFFBF4EC);
  static const onVerdigrisDark = Color(0xFF0F1A18);
  static const onVerdigrisLight = Color(0xFFF3FBF8);

  // Errors stay inside the brand's hue family so the palette keeps two hues.
  static const dangerDark = Color(0xFFE5826B);
  static const dangerLight = Color(0xFFA8402D);

  // Shadow bases.
  static const shadowDark = Color(0xFF070608);
  static const shadowLight = Color(0xFF5A4A3A);
  static const glassWhite = Color(0xFFFFFCF6);
}
