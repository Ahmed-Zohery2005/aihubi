import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the app's [ThemeData] from design tokens only.
abstract final class AppTheme {
  static ThemeData get dark => _build(Brightness.dark, AihubiPalette.dark);
  static ThemeData get light => _build(Brightness.light, AihubiPalette.light);

  static ThemeData _build(Brightness brightness, AihubiPalette p) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.brand,
      onPrimary: p.onBrand,
      primaryContainer: p.brandSoft,
      onPrimaryContainer: p.textPrimary,
      secondary: p.accent,
      onSecondary: p.onAccent,
      secondaryContainer: p.accentSoft,
      onSecondaryContainer: p.textPrimary,
      tertiary: p.accent,
      onTertiary: p.onAccent,
      error: p.danger,
      onError: p.onBrand,
      errorContainer: p.dangerSoft,
      onErrorContainer: p.textPrimary,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.background,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.surfaceRaised,
      surfaceContainerHighest: p.surfaceRaised,
      outline: p.borderStrong,
      outlineVariant: p.border,
      shadow: p.glassShadow,
      scrim: p.glassShadow,
      inverseSurface: p.textPrimary,
      onInverseSurface: p.background,
      inversePrimary: p.brand,
      surfaceTint: p.surface,
    );

    final textTheme = _textTheme(p);

    const buttonShape = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: Radii.smAll),
    );
    const buttonPadding = WidgetStatePropertyAll<EdgeInsetsGeometry>(
      EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.md),
    );
    const buttonText = WidgetStatePropertyAll<TextStyle>(TypeTokens.label);

    final inputBorder = OutlineInputBorder(
      borderRadius: Radii.smAll,
      borderSide: BorderSide(color: p.border),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      dividerColor: p.border,
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.brandSoft,
      hoverColor: p.brandSoft,
      focusColor: p.accentSoft,
      fontFamily: FontFamilies.body,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[p],
      appBarTheme: AppBarThemeData(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        surfaceTintColor: p.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TypeTokens.title.copyWith(color: p.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: Radii.mdAll,
          side: BorderSide(color: p.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.border,
        thickness: Sizes.hairline,
        space: Sizes.hairline,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          padding: buttonPadding,
          textStyle: buttonText,
          elevation: const WidgetStatePropertyAll<double>(0),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? p.border
                : p.brand,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? p.textMuted
                : p.onBrand,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          padding: buttonPadding,
          textStyle: buttonText,
          foregroundColor: WidgetStatePropertyAll<Color>(p.textPrimary),
          side: WidgetStateProperty.resolveWith(
            (states) => BorderSide(
              color: states.contains(WidgetState.disabled)
                  ? p.border
                  : p.borderStrong,
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          shape: buttonShape,
          padding: buttonPadding,
          textStyle: buttonText,
          foregroundColor: WidgetStatePropertyAll<Color>(p.brand),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll<Color>(p.textSecondary),
          shape: buttonShape,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: Space.md,
          vertical: Space.md,
        ),
        hintStyle: TypeTokens.body.copyWith(color: p.textMuted),
        labelStyle: TypeTokens.body.copyWith(color: p.textSecondary),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.accent, width: Sizes.focusRing),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.danger),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: p.danger, width: Sizes.focusRing),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.brandSoft,
        disabledColor: p.surface,
        side: BorderSide(color: p.border),
        shape: const RoundedRectangleBorder(borderRadius: Radii.smAll),
        labelStyle: TypeTokens.labelSmall.copyWith(color: p.textPrimary),
        secondaryLabelStyle: TypeTokens.labelSmall.copyWith(
          color: p.textPrimary,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: const WidgetStatePropertyAll<TextStyle>(
            TypeTokens.labelSmall,
          ),
          shape: buttonShape,
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: p.border),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? p.brandSoft
                : p.surface,
          ),
          foregroundColor: WidgetStatePropertyAll<Color>(p.textPrimary),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.brand,
        linearTrackColor: p.border,
        circularTrackColor: p.border,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: p.surface,
        modalBackgroundColor: p.surface,
        showDragHandle: true,
        dragHandleColor: p.borderStrong,
        constraints: const BoxConstraints(maxWidth: Sizes.sheetMaxWidth),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.textPrimary,
        contentTextStyle: TypeTokens.body.copyWith(color: p.background),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: Radii.smAll),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: p.surface,
        shape: const RoundedRectangleBorder(borderRadius: Radii.mdAll),
        titleTextStyle: TypeTokens.title.copyWith(color: p.textPrimary),
        contentTextStyle: TypeTokens.body.copyWith(color: p.textSecondary),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.textPrimary,
          borderRadius: Radii.smAll,
        ),
        textStyle: TypeTokens.bodySmall.copyWith(color: p.background),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.brand,
        selectionColor: p.brandSoft,
        selectionHandleColor: p.brand,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll<Color>(p.borderStrong),
        radius: const Radius.circular(Radii.pill),
      ),
    );
  }

  static TextTheme _textTheme(AihubiPalette p) {
    return TextTheme(
      displayLarge: TypeTokens.display.copyWith(color: p.textPrimary),
      displayMedium: TypeTokens.display.copyWith(color: p.textPrimary),
      displaySmall: TypeTokens.headline.copyWith(color: p.textPrimary),
      headlineLarge: TypeTokens.headline.copyWith(color: p.textPrimary),
      headlineMedium: TypeTokens.headline.copyWith(color: p.textPrimary),
      headlineSmall: TypeTokens.title.copyWith(color: p.textPrimary),
      titleLarge: TypeTokens.title.copyWith(color: p.textPrimary),
      titleMedium: TypeTokens.subtitle.copyWith(color: p.textPrimary),
      titleSmall: TypeTokens.label.copyWith(color: p.textPrimary),
      bodyLarge: TypeTokens.bodyLarge.copyWith(color: p.textPrimary),
      bodyMedium: TypeTokens.body.copyWith(color: p.textPrimary),
      bodySmall: TypeTokens.bodySmall.copyWith(color: p.textSecondary),
      labelLarge: TypeTokens.label.copyWith(color: p.textPrimary),
      labelMedium: TypeTokens.labelSmall.copyWith(color: p.textPrimary),
      labelSmall: TypeTokens.labelSmall.copyWith(color: p.textSecondary),
    );
  }
}
