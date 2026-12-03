import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/features/text/presentation/text_session_controller.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

/// One turn of the conversation.
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.turn});

  final ChatTurn turn;

  bool get _isUser => turn.role == ChatRole.user;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: turn.text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final header = _isUser
        ? null
        : Row(
            children: [
              Text(
                turn.modelName ?? 'Assistant',
                style: TypeTokens.mono.copyWith(color: palette.textMuted),
              ),
              if (turn.stopped) ...[
                const SizedBox(width: Space.sm),
                Text(
                  'stopped',
                  style: TypeTokens.mono.copyWith(color: palette.danger),
                ),
              ],
              const Spacer(),
              if (!turn.streaming && turn.text.isNotEmpty)
                IconButton(
                  tooltip: 'Copy',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _copy(context),
                  icon: const Icon(AppIcons.copy, size: Sizes.iconSm),
                ),
            ],
          );

    final content = turn.text.isEmpty && turn.streaming
        ? const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.sm),
            child: SizedBox(
              width: Sizes.logoTileLg,
              child: LinearProgressIndicator(
                minHeight: Sizes.progressHeight,
                borderRadius: Radii.pillAll,
              ),
            ),
          )
        : SelectableText(
            turn.text,
            style: TypeTokens.bodyLarge.copyWith(color: palette.textPrimary),
          );

    return Align(
      alignment: _isUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _isUser ? Sizes.userBubbleMaxWidth : Sizes.contentMaxWidth,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _isUser ? palette.surfaceRaised : palette.surface,
            borderRadius: Radii.mdAll,
            border: Border.all(color: palette.border),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.md,
              Space.md,
              Space.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [?header, content],
            ),
          ),
        ),
      ),
    );
  }
}
