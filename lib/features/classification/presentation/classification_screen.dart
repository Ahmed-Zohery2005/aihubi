import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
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
import 'package:aihubi/features/classification/presentation/classification_controller.dart';
import 'package:aihubi/features/classification/presentation/widgets/label_bars.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class ClassificationScreen extends ConsumerWidget {
  const ClassificationScreen({super.key});

  static const _capability = AiCapability.classification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(classificationSessionProvider);
    final controller = ref.read(classificationSessionProvider.notifier);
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
      workspace: _ClassifierWorkspace(session: session, selected: selected),
    );
  }
}

/// Stateful because it owns the text and label [TextEditingController]s.
class _ClassifierWorkspace extends ConsumerStatefulWidget {
  const _ClassifierWorkspace({required this.session, required this.selected});

  final ClassificationState session;
  final RankedModel? selected;

  @override
  ConsumerState<_ClassifierWorkspace> createState() =>
      _ClassifierWorkspaceState();
}

class _ClassifierWorkspaceState extends ConsumerState<_ClassifierWorkspace> {
  static const _maxImageSide = 1600.0;
  static const _imageQuality = 90;

  final _text = TextEditingController();
  final _labels = TextEditingController();

  @override
  void initState() {
    super.initState();
    _text.addListener(_onChanged);
    _labels.text = widget.session.labels.join(', ');
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _text
      ..removeListener(_onChanged)
      ..dispose();
    _labels.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxImageSide,
        maxHeight: _maxImageSide,
        imageQuality: _imageQuality,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the image picker.')),
      );
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    ref
        .read(classificationSessionProvider.notifier)
        .setImage(
          PickedImage(
            bytes: bytes,
            mimeType: file.mimeType ?? _mimeFromName(file.name),
            name: file.name,
          ),
        );
  }

  static String _mimeFromName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final controller = ref.read(classificationSessionProvider.notifier);
    final session = widget.session;
    final model = widget.selected;
    final mode = session.inputFor(model?.model);
    final acceptsLabels =
        mode == ModelInput.text && model?.model.fitFor(AiTask.topic) != null;
    final labelsRequired = session.task == AiTask.topic;

    final hasInput = switch (mode) {
      ModelInput.text => _text.text.trim().isNotEmpty,
      ModelInput.image => session.image != null,
    };
    final enoughLabels = !labelsRequired || session.labels.length >= 2;
    final canRun = !session.running && hasInput && enoughLabels;

    return WorkspaceFrame(
      child: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          Row(
            children: [
              const Expanded(child: SectionLabel('Input')),
              if (model != null && model.model.inputs.length > 1)
                SegmentedButton<ModelInput>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ModelInput.text,
                      label: Text('Text'),
                      icon: Icon(AppIcons.textAa, size: Sizes.iconSm),
                    ),
                    ButtonSegment(
                      value: ModelInput.image,
                      label: Text('Image'),
                      icon: Icon(AppIcons.image, size: Sizes.iconSm),
                    ),
                  ],
                  selected: {mode},
                  onSelectionChanged: (value) =>
                      controller.setInputMode(value.first),
                ),
            ],
          ),
          const SizedBox(height: Space.sm),
          if (mode == ModelInput.text)
            TextField(
              controller: _text,
              minLines: 4,
              maxLines: 10,
              style: TypeTokens.bodyLarge.copyWith(color: palette.textPrimary),
              decoration: InputDecoration(hintText: _hintFor(session.task)),
            )
          else
            _ImageInput(
              image: session.image,
              onPick: _pickImage,
              onClear: controller.clearImage,
            ),
          if (acceptsLabels) ...[
            const SizedBox(height: Space.lg),
            SectionLabel(labelsRequired ? 'Labels' : 'Labels (optional)'),
            TextField(
              controller: _labels,
              onChanged: controller.setLabelsFromText,
              style: TypeTokens.body.copyWith(color: palette.textPrimary),
              decoration: InputDecoration(
                hintText: labelsRequired
                    ? 'e.g. billing, bug report, feature request'
                    : 'Leave empty to use the default set',
                helperText: labelsRequired
                    ? 'At least two, separated by commas.'
                    : null,
              ),
            ),
          ],
          const SizedBox(height: Space.lg),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.icon(
              onPressed: model != null && canRun
                  ? () => controller.classify(text: _text.text, model: model)
                  : null,
              icon: const Icon(AppIcons.tag, size: Sizes.iconSm),
              label: Text(session.running ? 'Classifying…' : 'Classify'),
            ),
          ),
          if (session.running) ...[
            const SizedBox(height: Space.md),
            const LinearProgressIndicator(
              minHeight: Sizes.progressHeight,
              borderRadius: Radii.pillAll,
            ),
          ],
          if (session.failure case final failure?) ...[
            const SizedBox(height: Space.lg),
            FailureBanner(failure: failure, onDismiss: controller.dismissFailure),
          ],
          const SizedBox(height: Space.xl),
          if (session.outcome case final outcome?) ...[
            SectionLabel(
              '${outcome.task.label} · ${outcome.modelName}',
            ),
            if (outcome.labels.isEmpty)
              Text(
                'No labels came back.',
                style: TypeTokens.body.copyWith(color: palette.textMuted),
              )
            else
              LabelBars(labels: outcome.labels),
          ] else if (!session.running)
            const WorkspaceHint(
              icon: AppIcons.tag,
              text: 'Results show here with a confidence for each label.',
            ),
        ],
      ),
    );
  }

  static String _hintFor(AiTask task) => switch (task) {
    AiTask.sentiment => 'Paste a review, message or post…',
    AiTask.topic => 'Paste the text to sort into your labels…',
    AiTask.emotion => 'Paste text to read its emotions…',
    AiTask.language => 'Paste text in any language…',
    AiTask.moderation => 'Paste text to check against safety policies…',
    _ => 'Paste text to classify…',
  };
}

class _ImageInput extends StatelessWidget {
  const _ImageInput({
    required this.image,
    required this.onPick,
    required this.onClear,
  });

  final PickedImage? image;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final picked = image;
    if (picked == null) {
      return OutlinedButton.icon(
        onPressed: onPick,
        icon: const Icon(AppIcons.imageSquare, size: Sizes.iconSm),
        label: const Text('Choose an image'),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: Radii.smAll,
          child: Image.memory(
            picked.bytes,
            height: Sizes.imagePreviewHeight,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                picked.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TypeTokens.mono.copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: Space.sm),
              Wrap(
                spacing: Space.sm,
                children: [
                  OutlinedButton(onPressed: onPick, child: const Text('Replace')),
                  TextButton(onPressed: onClear, child: const Text('Remove')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
