import 'package:material_ui/material_ui.dart';

/// Font families bundled in `assets/fonts`.
abstract final class FontFamilies {
  /// Headings: a grotesque with ink traps and character.
  static const display = 'BricolageGrotesque';

  /// Body and UI text.
  static const body = 'IBMPlexSans';

  /// Model ids, token counts and other machine values.
  static const mono = 'IBMPlexMono';
}

/// Type scale. Sizes and line heights are the only place these numbers live.
abstract final class TypeTokens {
  static const display = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 40,
    height: 1.05,
    letterSpacing: -0.8,
  );

  static const headline = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w700,
    fontSize: 28,
    height: 1.12,
    letterSpacing: -0.4,
  );

  static const title = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w600,
    fontSize: 20,
    height: 1.2,
    letterSpacing: -0.2,
  );

  static const subtitle = TextStyle(
    fontFamily: FontFamilies.display,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    height: 1.25,
  );

  static const bodyLarge = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w400,
    fontSize: 16,
    height: 1.5,
  );

  static const body = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w400,
    fontSize: 14,
    height: 1.45,
  );

  static const bodySmall = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w400,
    fontSize: 12,
    height: 1.4,
  );

  static const label = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w600,
    fontSize: 14,
    height: 1.2,
    letterSpacing: 0.1,
  );

  static const labelSmall = TextStyle(
    fontFamily: FontFamilies.body,
    fontWeight: FontWeight.w500,
    fontSize: 12,
    height: 1.2,
    letterSpacing: 0.2,
  );

  static const mono = TextStyle(
    fontFamily: FontFamilies.mono,
    fontWeight: FontWeight.w400,
    fontSize: 12,
    height: 1.35,
  );

  static const monoStrong = TextStyle(
    fontFamily: FontFamilies.mono,
    fontWeight: FontWeight.w500,
    fontSize: 13,
    height: 1.3,
  );

  /// Large index numerals on capability cards ("01", "02").
  static const numeral = TextStyle(
    fontFamily: FontFamilies.mono,
    fontWeight: FontWeight.w500,
    fontSize: 13,
    height: 1,
    letterSpacing: 1.2,
  );
}
