import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

/// The prompt box. Enter sends on hardware keyboards; Shift+Enter adds a
/// new line.
///
/// Stateful because it owns the [TextEditingController] and [FocusNode].
class Composer extends StatefulWidget {
  const Composer({
    super.key,
    required this.hint,
    required this.enabled,
    required this.busy,
    required this.onSend,
    required this.onStop,
  });

  final String hint;

  /// False when no model can be used yet.
  final bool enabled;

  /// True while an answer is streaming.
  final bool busy;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _canSend =>
      widget.enabled && !widget.busy && _controller.text.trim().isNotEmpty;

  void _submit() {
    if (!_canSend) return;
    widget.onSend(_controller.text);
    _controller.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.enter): _submit,
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: Sizes.composerMaxHeight,
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  minLines: 1,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  style: TypeTokens.bodyLarge.copyWith(
                    color: palette.textPrimary,
                  ),
                  decoration: InputDecoration(hintText: widget.hint),
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.sm),
          if (widget.busy)
            OutlinedButton.icon(
              onPressed: widget.onStop,
              icon: const Icon(AppIcons.stop, size: Sizes.iconSm),
              label: const Text('Stop'),
            )
          else
            FilledButton.icon(
              onPressed: _canSend ? _submit : null,
              icon: const Icon(
                AppIcons.paperPlaneRight,
                size: Sizes.iconSm,
              ),
              label: const Text('Send'),
            ),
        ],
      ),
    );
  }
}
