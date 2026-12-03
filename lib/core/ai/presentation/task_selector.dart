import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// "What do you need?" — picks the task that ranks the models below it.
class TaskSelector extends StatelessWidget {
  const TaskSelector({
    super.key,
    required this.capability,
    required this.selected,
    required this.onSelected,
    this.scrollable = false,
  });

  final AiCapability capability;
  final AiTask selected;
  final ValueChanged<AiTask> onSelected;

  /// A single horizontally scrolling row instead of a wrapping block.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final chips = [
      for (final task in AiTask.of(capability))
        Tooltip(
          message: task.hint,
          child: ChoiceChip(
            selected: task == selected,
            onSelected: (_) => onSelected(task),
            avatar: Icon(
              task.icon,
              size: Sizes.iconSm,
              color: task == selected ? palette.brand : palette.textSecondary,
            ),
            label: Text(task.label),
            labelStyle: TypeTokens.labelSmall.copyWith(
              color: task == selected
                  ? palette.textPrimary
                  : palette.textSecondary,
            ),
            side: BorderSide(
              color: task == selected ? palette.brand : palette.border,
            ),
          ),
        ),
    ];

    final hint = Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Text(
        selected.hint,
        style: TypeTokens.bodySmall.copyWith(color: palette.textMuted),
      ),
    );

    if (scrollable) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final chip in chips)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: Space.sm),
                    child: chip,
                  ),
              ],
            ),
          ),
          hint,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: Space.sm, runSpacing: Space.sm, children: chips),
        hint,
      ],
    );
  }
}
