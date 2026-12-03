import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Labels as horizontal bars, the top label in the brand color.
class LabelBars extends StatelessWidget {
  const LabelBars({super.key, required this.labels});

  final List<ClassificationLabel> labels;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < labels.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        labels[i].label,
                        overflow: TextOverflow.ellipsis,
                        style: (i == 0 ? TypeTokens.label : TypeTokens.body)
                            .copyWith(color: palette.textPrimary),
                      ),
                    ),
                    Text(
                      '${(labels[i].confidence * 100).toStringAsFixed(1)}%',
                      style: TypeTokens.monoStrong.copyWith(
                        color: i == 0 ? palette.brand : palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.xs),
                ClipRRect(
                  borderRadius: Radii.pillAll,
                  child: LinearProgressIndicator(
                    value: labels[i].confidence,
                    minHeight: Sizes.labelBarHeight,
                    color: i == 0 ? palette.brand : palette.borderStrong,
                    backgroundColor: palette.surfaceRaised,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
