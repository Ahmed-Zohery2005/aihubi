import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/ai/presentation/capability_scaffold.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/core/ai/presentation/failure_banner.dart';
import 'package:aihubi/core/ai/presentation/model_picker.dart';
import 'package:aihubi/core/ai/presentation/task_selector.dart';
import 'package:aihubi/core/theme/aihubi_palette.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:aihubi/core/theme/tokens/radius_tokens.dart';
import 'package:aihubi/core/theme/tokens/spacing_tokens.dart';
import 'package:aihubi/core/theme/tokens/type_tokens.dart';
import 'package:aihubi/core/widgets/section_label.dart';
import 'package:aihubi/core/widgets/status_chip.dart';
import 'package:aihubi/features/video/presentation/video_studio_controller.dart';
import 'package:aihubi/features/video/presentation/widgets/video_result_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class VideoScreen extends ConsumerWidget {
  const VideoScreen({super.key});

  static const _capability = AiCapability.video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studio = ref.watch(videoStudioProvider);
    final controller = ref.read(videoStudioProvider.notifier);
    final ranked =
        ref
            .watch(capabilityCatalogProvider(_capability))
            .value
            ?.rankedFor(studio.task) ??
        const <RankedModel>[];
    final selected = resolveSelection(ranked, studio.modelKey);

    return CapabilityScaffold(
      capability: _capability,
      taskSelector: (wide) => TaskSelector(
        capability: _capability,
        selected: studio.task,
        onSelected: controller.selectTask,
        scrollable: !wide,
      ),
      modelPicker: (wide) => ModelPicker(
        capability: _capability,
        task: studio.task,
        selectedKey: selected?.key,
        onSelected: controller.selectModel,
        horizontal: !wide,
      ),
      workspace: _StudioWorkspace(studio: studio, selected: selected),
    );
  }
}

/// Stateful because it owns the prompt's [TextEditingController].
class _StudioWorkspace extends ConsumerStatefulWidget {
  const _StudioWorkspace({required this.studio, required this.selected});

  final VideoStudioState studio;
  final RankedModel? selected;

  @override
  ConsumerState<_StudioWorkspace> createState() => _StudioWorkspaceState();
}

class _StudioWorkspaceState extends ConsumerState<_StudioWorkspace> {
  final _prompt = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prompt.addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _prompt
      ..removeListener(_onChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final controller = ref.read(videoStudioProvider.notifier);
    final studio = widget.studio;
    final model = widget.selected;
    final spec = model?.model.video;
    final aspect = studio.aspectFor(spec);
    final duration = studio.durationFor(spec);
    final canGenerate =
        !studio.submitting && _prompt.text.trim().isNotEmpty;

    return WorkspaceFrame(
      child: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          const SectionLabel('Prompt'),
          TextField(
            controller: _prompt,
            minLines: 3,
            maxLines: 6,
            style: TypeTokens.bodyLarge.copyWith(color: palette.textPrimary),
            decoration: const InputDecoration(
              hintText:
                  'Describe the shot: subject, action, camera, light, sound…',
            ),
          ),
          const SizedBox(height: Space.lg),
          Wrap(
            spacing: Space.xl,
            runSpacing: Space.md,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (spec != null && spec.aspectRatios.length > 1)
                SegmentedButton<VideoAspectRatio>(
                  showSelectedIcon: false,
                  segments: [
                    for (final ratio in spec.aspectRatios)
                      ButtonSegment(value: ratio, label: Text(ratio.label)),
                  ],
                  selected: {aspect},
                  onSelectionChanged: (value) =>
                      controller.setAspectRatio(value.first),
                ),
              if (spec != null && spec.durationsSeconds.isNotEmpty)
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (final seconds in spec.durationsSeconds)
                      ButtonSegment(value: seconds, label: Text('${seconds}s')),
                  ],
                  selected: {?duration},
                  emptySelectionAllowed: duration == null,
                  onSelectionChanged: (value) {
                    if (value.isNotEmpty) controller.setDuration(value.first);
                  },
                ),
              FilledButton.icon(
                onPressed: model != null && canGenerate
                    ? () => controller.generate(_prompt.text, model)
                    : null,
                icon: const Icon(
                  AppIcons.filmSlate,
                  size: Sizes.iconSm,
                ),
                label: Text(studio.submitting ? 'Submitting…' : 'Generate'),
              ),
            ],
          ),
          if (model != null) ...[
            const SizedBox(height: Space.sm),
            Text(
              _summary(model, aspect, duration, draft: studio.task == AiTask.quickDraft),
              style: TypeTokens.mono.copyWith(color: palette.textMuted),
            ),
          ],
          if (studio.failure case final failure?) ...[
            const SizedBox(height: Space.lg),
            FailureBanner(
              failure: failure,
              onDismiss: controller.dismissFailure,
            ),
          ],
          const SizedBox(height: Space.xl),
          if (studio.runs.isEmpty)
            const WorkspaceHint(
              icon: AppIcons.filmStrip,
              text:
                  'Generated clips appear here. Video takes a minute or two, '
                  'and you can keep working meanwhile.',
            )
          else ...[
            const SectionLabel('This session'),
            for (final run in studio.runs)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: _RunCard(
                  run: run,
                  onRemove: () => controller.removeRun(run.id),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static String _summary(
    RankedModel model,
    VideoAspectRatio aspect,
    int? duration, {
    required bool draft,
  }) {
    final parts = [
      model.model.displayName,
      aspect.label,
      if (duration != null) '${duration}s' else 'length set by model',
      if (draft) 'draft quality',
    ];
    return parts.join(' · ');
  }
}

class _RunCard extends StatelessWidget {
  const _RunCard({required this.run, required this.onRemove});

  final VideoRun run;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final status = run.status;

    final (chip, body) = switch (status) {
      VideoQueued() => (
        const StatusChip(label: 'Queued'),
        const LinearProgressIndicator(
          minHeight: Sizes.progressHeight,
          borderRadius: Radii.pillAll,
        ),
      ),
      VideoRunning(:final progress) => (
        StatusChip(
          label: progress == null
              ? 'Rendering'
              : 'Rendering ${(progress * 100).round()}%',
          tone: ChipTone.brand,
        ),
        LinearProgressIndicator(
          value: progress,
          minHeight: Sizes.progressHeight,
          borderRadius: Radii.pillAll,
        ),
      ),
      VideoSucceeded(:final output) => (
        const StatusChip(label: 'Ready', tone: ChipTone.accent),
        VideoResultView(output: output, aspectRatio: run.aspectRatio),
      ),
      VideoFailed(:final failure) => (
        const StatusChip(label: 'Failed', tone: ChipTone.danger),
        FailureBanner(failure: failure),
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: palette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                chip,
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Text(
                    run.modelName,
                    style: TypeTokens.mono.copyWith(color: palette.textMuted),
                  ),
                ),
                if (status.isTerminal)
                  IconButton(
                    tooltip: 'Remove',
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                    icon: const Icon(
                      AppIcons.trash,
                      size: Sizes.iconSm,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Text(
              run.prompt,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TypeTokens.body.copyWith(color: palette.textPrimary),
            ),
            const SizedBox(height: Space.md),
            body,
          ],
        ),
      ),
    );
  }
}
