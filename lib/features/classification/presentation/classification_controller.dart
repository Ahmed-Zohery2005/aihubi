import 'dart:typed_data';

import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/presentation/ai_copy.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final class PickedImage {
  const PickedImage({
    required this.bytes,
    required this.mimeType,
    required this.name,
  });

  final Uint8List bytes;
  final String mimeType;
  final String name;
}

final class ClassificationOutcome {
  const ClassificationOutcome({
    required this.labels,
    required this.modelName,
    required this.task,
  });

  final List<ClassificationLabel> labels;
  final String modelName;
  final AiTask task;
}

final class ClassificationState {
  const ClassificationState({
    this.task = AiTask.sentiment,
    this.modelKey,
    this.inputMode = ModelInput.text,
    this.labels = const [],
    this.image,
    this.running = false,
    this.outcome,
    this.failure,
  });

  final AiTask task;
  final String? modelKey;

  /// The input the user chose; see [inputFor] for what is actually used.
  final ModelInput inputMode;
  final List<String> labels;
  final PickedImage? image;
  final bool running;
  final ClassificationOutcome? outcome;
  final AiFailure? failure;

  /// The input mode that [model] can take, preferring the user's choice.
  ModelInput inputFor(AiModel? model) {
    if (model == null || model.accepts(inputMode)) return inputMode;
    return model.inputs.first;
  }

  ClassificationState copyWith({
    AiTask? task,
    String? modelKey,
    ModelInput? inputMode,
    List<String>? labels,
    PickedImage? image,
    bool clearImage = false,
    bool? running,
    ClassificationOutcome? outcome,
    bool clearOutcome = false,
    AiFailure? failure,
    bool clearFailure = false,
  }) {
    return ClassificationState(
      task: task ?? this.task,
      modelKey: modelKey ?? this.modelKey,
      inputMode: inputMode ?? this.inputMode,
      labels: labels ?? this.labels,
      image: clearImage ? null : image ?? this.image,
      running: running ?? this.running,
      outcome: clearOutcome ? null : outcome ?? this.outcome,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

/// Labels text or images with the selected classifier.
class ClassificationController extends Notifier<ClassificationState> {
  @override
  ClassificationState build() => const ClassificationState();

  void selectTask(AiTask task) => state = state.copyWith(
    task: task,
    inputMode: task.preferredInput,
    clearOutcome: true,
  );

  void selectModel(String key) => state = state.copyWith(modelKey: key);

  void setInputMode(ModelInput mode) => state = state.copyWith(inputMode: mode);

  void setImage(PickedImage image) =>
      state = state.copyWith(image: image, inputMode: ModelInput.image);

  void clearImage() => state = state.copyWith(clearImage: true);

  void dismissFailure() => state = state.copyWith(clearFailure: true);

  /// Parses a comma- or newline-separated label list.
  void setLabelsFromText(String raw) {
    final labels = raw
        .split(RegExp(r'[,\n]'))
        .map((label) => label.trim())
        .where((label) => label.isNotEmpty)
        .toSet()
        .toList();
    state = state.copyWith(labels: labels);
  }

  Future<void> classify({required String text, required RankedModel model}) async {
    final provider = model.provider;
    if (state.running || provider is! ClassificationProvider) return;

    final mode = state.inputFor(model.model);
    final ClassificationInput input;
    switch (mode) {
      case ModelInput.text:
        final trimmed = text.trim();
        if (trimmed.isEmpty) return;
        input = ClassificationTextInput(trimmed);
      case ModelInput.image:
        final image = state.image;
        if (image == null) return;
        input = ClassificationImageInput(
          bytes: image.bytes,
          mimeType: image.mimeType,
        );
    }

    final task = state.task;
    state = state.copyWith(running: true, clearFailure: true);
    try {
      final labels = await provider.classify(
        ClassificationRequest(
          modelId: model.model.id,
          task: task,
          input: input,
          candidateLabels: state.labels,
        ),
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        running: false,
        outcome: ClassificationOutcome(
          labels: labels,
          modelName: model.model.displayName,
          task: task,
        ),
      );
    } on AiFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(running: false, failure: failure);
    }
  }
}

final classificationSessionProvider =
    NotifierProvider<ClassificationController, ClassificationState>(
      ClassificationController.new,
    );
