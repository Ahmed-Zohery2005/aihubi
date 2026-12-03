import 'package:aihubi/core/theme/tokens/color_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic colors for the current theme, exposed as a [ThemeExtension].
@immutable
class AihubiPalette extends ThemeExtension<AihubiPalette> {
  const AihubiPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.brand,
    required this.onBrand,
    required this.brandSoft,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.danger,
    required this.dangerSoft,
    required this.glassFill,
    required this.glassHighlight,
    required this.glassEdge,
    required this.glassShadow,
  });

  static final dark = AihubiPalette(
    background: ColorTokens.graphite900,
    surface: ColorTokens.graphite800,
    surfaceRaised: ColorTokens.graphite700,
    border: ColorTokens.graphite600,
    borderStrong: ColorTokens.graphite500,
    textPrimary: ColorTokens.bone100,
    textSecondary: ColorTokens.bone300,
    textMuted: ColorTokens.bone500,
    brand: ColorTokens.oxideDark,
    onBrand: ColorTokens.onOxideDark,
    brandSoft: ColorTokens.oxideDark.withValues(alpha: 0.14),
    accent: ColorTokens.verdigrisDark,
    onAccent: ColorTokens.onVerdigrisDark,
    accentSoft: ColorTokens.verdigrisDark.withValues(alpha: 0.16),
    danger: ColorTokens.dangerDark,
    dangerSoft: ColorTokens.dangerDark.withValues(alpha: 0.14),
    glassFill: ColorTokens.glassWhite.withValues(alpha: 0.07),
    glassHighlight: ColorTokens.glassWhite.withValues(alpha: 0.22),
    glassEdge: ColorTokens.glassWhite.withValues(alpha: 0.18),
    glassShadow: ColorTokens.shadowDark.withValues(alpha: 0.55),
  );

  static final light = AihubiPalette(
    background: ColorTokens.paper100,
    surface: ColorTokens.paper50,
    surfaceRaised: ColorTokens.paper0,
    border: ColorTokens.paper300,
    borderStrong: ColorTokens.paper400,
    textPrimary: ColorTokens.ink900,
    textSecondary: ColorTokens.ink700,
    textMuted: ColorTokens.ink500,
    brand: ColorTokens.oxideLight,
    onBrand: ColorTokens.onOxideLight,
    brandSoft: ColorTokens.oxideLight.withValues(alpha: 0.12),
    accent: ColorTokens.verdigrisLight,
    onAccent: ColorTokens.onVerdigrisLight,
    accentSoft: ColorTokens.verdigrisLight.withValues(alpha: 0.13),
    danger: ColorTokens.dangerLight,
    dangerSoft: ColorTokens.dangerLight.withValues(alpha: 0.12),
    glassFill: ColorTokens.glassWhite.withValues(alpha: 0.55),
    glassHighlight: ColorTokens.glassWhite.withValues(alpha: 0.9),
    glassEdge: ColorTokens.ink900.withValues(alpha: 0.12),
    glassShadow: ColorTokens.shadowLight.withValues(alpha: 0.22),
  );

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color brand;
  final Color onBrand;
  final Color brandSoft;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color danger;
  final Color dangerSoft;
  final Color glassFill;
  final Color glassHighlight;
  final Color glassEdge;
  final Color glassShadow;

  @override
  AihubiPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? brand,
    Color? onBrand,
    Color? brandSoft,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? danger,
    Color? dangerSoft,
    Color? glassFill,
    Color? glassHighlight,
    Color? glassEdge,
    Color? glassShadow,
  }) {
    return AihubiPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      brandSoft: brandSoft ?? this.brandSoft,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      danger: danger ?? this.danger,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      glassFill: glassFill ?? this.glassFill,
      glassHighlight: glassHighlight ?? this.glassHighlight,
      glassEdge: glassEdge ?? this.glassEdge,
      glassShadow: glassShadow ?? this.glassShadow,
    );
  }

  @override
  AihubiPalette lerp(AihubiPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AihubiPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceRaised: mix(surfaceRaised, other.surfaceRaised),
      border: mix(border, other.border),
      borderStrong: mix(borderStrong, other.borderStrong),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      textMuted: mix(textMuted, other.textMuted),
      brand: mix(brand, other.brand),
      onBrand: mix(onBrand, other.onBrand),
      brandSoft: mix(brandSoft, other.brandSoft),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      accentSoft: mix(accentSoft, other.accentSoft),
      danger: mix(danger, other.danger),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
      glassFill: mix(glassFill, other.glassFill),
      glassHighlight: mix(glassHighlight, other.glassHighlight),
      glassEdge: mix(glassEdge, other.glassEdge),
      glassShadow: mix(glassShadow, other.glassShadow),
    );
  }
}

extension AihubiThemeContext on BuildContext {
  /// The [AihubiPalette] of the nearest theme.
  AihubiPalette get palette =>
      Theme.of(this).extension<AihubiPalette>() ?? AihubiPalette.dark;

  TextTheme get textStyles => Theme.of(this).textTheme;
}
