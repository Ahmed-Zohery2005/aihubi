import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Small uppercase label that introduces a group of controls.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: TypeTokens.numeral.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
