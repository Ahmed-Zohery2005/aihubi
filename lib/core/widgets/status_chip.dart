import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';

enum ChipTone { neutral, brand, accent, danger }

/// A compact, non-interactive label such as "Ready", "Mock" or "Best".
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    this.tone = ChipTone.neutral,
    this.icon,
  });

  final String label;
  final ChipTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (background, foreground) = switch (tone) {
      ChipTone.neutral => (palette.surfaceRaised, palette.textSecondary),
      ChipTone.brand => (palette.brandSoft, palette.brand),
      ChipTone.accent => (palette.accentSoft, palette.accent),
      ChipTone.danger => (palette.dangerSoft, palette.danger),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: Radii.smAll,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xxs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: Sizes.iconSm - Space.xs, color: foreground),
              const SizedBox(width: Space.xs),
            ],
            Text(label, style: TypeTokens.labelSmall.copyWith(color: foreground)),
          ],
        ),
      ),
    );
  }
}
