import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/presentation/capability_scaffold.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/core/ai/presentation/failure_banner.dart';
import 'package:aihubi/core/ai/presentation/model_picker.dart';
import 'package:aihubi/core/ai/presentation/task_selector.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/features/text/domain/text_task_presets.dart';
import 'package:aihubi/features/text/presentation/text_session_controller.dart';
import 'package:aihubi/features/text/presentation/widgets/composer.dart';
import 'package:aihubi/features/text/presentation/widgets/message_bubble.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class TextScreen extends ConsumerWidget {
  const TextScreen({super.key});

  static const _capability = AiCapability.text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(textSessionProvider);
    final controller = ref.read(textSessionProvider.notifier);
    final ranked =
        ref
            .watch(capabilityCatalogProvider(_capability))
            .value
            ?.rankedFor(session.task) ??
        const <RankedModel>[];
    final selected = resolveSelection(ranked, session.modelKey);

    return CapabilityScaffold(
      capability: _capability,
      taskSelector: (wide) => TaskSelector(
        capability: _capability,
        selected: session.task,
        onSelected: controller.selectTask,
        scrollable: !wide,
      ),
      modelPicker: (wide) => ModelPicker(
        capability: _capability,
        task: session.task,
        selectedKey: selected?.key,
        onSelected: controller.selectModel,
        horizontal: !wide,
      ),
      workspace: _ChatWorkspace(session: session, selected: selected),
    );
  }
}

class _ChatWorkspace extends ConsumerWidget {
  const _ChatWorkspace({required this.session, required this.selected});

  final TextSessionState session;
  final RankedModel? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final controller = ref.read(textSessionProvider.notifier);
    final turns = session.turns;
    final model = selected;

    return WorkspaceFrame(
      child: Column(
        children: [
          if (turns.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.sm,
                Space.sm,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _usageLine(session),
                      style: TypeTokens.mono.copyWith(color: palette.textMuted),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: controller.clear,
                    icon: const Icon(
                      AppIcons.eraser,
                      size: Sizes.iconSm,
                    ),
                    label: const Text('New chat'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: turns.isEmpty
                ? WorkspaceHint(
                    icon: AppIcons.chatCircleText,
                    text: model == null
                        ? 'Pick a model to start.'
                        : 'Ready with ${model.model.displayName}.\n'
                              'The task you pick shapes its instructions.',
                  )
                : ListView.separated(
                    reverse: true,
                    padding: const EdgeInsets.all(Space.lg),
                    itemCount: turns.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: Space.md),
                    itemBuilder: (context, index) =>
                        MessageBubble(turn: turns[turns.length - 1 - index]),
                  ),
          ),
          if (session.failure case final failure?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.lg),
              child: FailureBanner(
                failure: failure,
                onDismiss: controller.dismissFailure,
              ),
            ),
          Composer(
            hint: TextTaskPresets.composerHint(session.task),
            enabled: model != null,
            busy: session.isStreaming,
            onSend: (prompt) {
              if (model != null) controller.send(prompt, model);
            },
            onStop: controller.stop,
          ),
        ],
      ),
    );
  }

  static String _usageLine(TextSessionState session) {
    final input = session.inputTokens;
    final output = session.outputTokens;
    if (input == null && output == null) return '';
    return 'last answer · ${input ?? '–'} in / ${output ?? '–'} out tokens';
  }
}
