import 'dart:typed_data';

import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';

sealed class ClassificationInput {
  const ClassificationInput();

  ModelInput get kind;
}

// Named with a prefix to avoid clashing with Flutter's services.TextInput.
final class ClassificationTextInput extends ClassificationInput {
  const ClassificationTextInput(this.text);

  final String text;

  @override
  ModelInput get kind => ModelInput.text;
}

final class ClassificationImageInput extends ClassificationInput {
  const ClassificationImageInput({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;

  @override
  ModelInput get kind => ModelInput.image;
}

final class ClassificationRequest {
  const ClassificationRequest({
    required this.modelId,
    required this.task,
    required this.input,
    this.candidateLabels = const [],
    this.topK = 5,
  });

  final String modelId;
  final AiTask task;
  final ClassificationInput input;

  /// Labels to choose from. Empty means the model's own label set.
  final List<String> candidateLabels;
  final int topK;
}

final class ClassificationLabel {
  const ClassificationLabel(this.label, this.confidence);

  final String label;

  /// 0..1.
  final double confidence;
}

abstract interface class ClassificationProvider implements AiProvider {
  Future<List<AiModel>> listClassificationModels();

  /// Labels sorted by confidence, highest first, at most `request.topK`.
  Future<List<ClassificationLabel>> classify(ClassificationRequest request);
}
