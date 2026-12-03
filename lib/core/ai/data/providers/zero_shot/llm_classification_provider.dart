import 'dart:convert';

import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';

/// Turns any [TextProvider] into a zero-shot classifier: the model is asked
/// to pick labels and return them as JSON. It reuses the wrapped provider's
/// key, so no extra setup is needed.
final class LlmClassificationProvider implements ClassificationProvider {
  LlmClassificationProvider({required this._inner, this.modelIds});

  final TextProvider _inner;

  /// Text models to expose. Null exposes every model of [_inner].
  final Set<String>? modelIds;

  static const _maxOutputTokens = 600;

  static const _fit = <AiTask, TaskFit>{
    AiTask.emotion: TaskFit.best,
    AiTask.sentiment: TaskFit.good,
    AiTask.topic: TaskFit.good,
    AiTask.language: TaskFit.good,
    AiTask.moderation: TaskFit.good,
  };

  /// Default label sets when the user gives none.
  static const defaultLabels = <AiTask, List<String>>{
    AiTask.sentiment: ['positive', 'neutral', 'negative'],
    AiTask.emotion: [
      'joy',
      'sadness',
      'anger',
      'fear',
      'surprise',
      'disgust',
      'neutral',
    ],
    AiTask.moderation: [
      'safe',
      'harassment',
      'hate',
      'sexual',
      'violence',
      'self-harm',
      'illicit',
    ],
  };

  @override
  String get id => '${_inner.id}-zero-shot';

  @override
  String get displayName => '${_inner.displayName} (zero-shot)';

  @override
  ProviderBrand get brand => _inner.brand;

  @override
  ProviderCredential get credential => _inner.credential;

  @override
  bool get isMock => _inner.isMock;

  @override
  Future<List<AiModel>> listClassificationModels() async {
    final textModels = await _inner.listTextModels();
    final allowed = modelIds;
    return [
      for (final model in textModels)
        if (allowed == null || allowed.contains(model.id))
          AiModel(
            id: model.id,
            providerId: id,
            capability: AiCapability.classification,
            displayName: model.displayName,
            summary: 'Zero-shot labels, any language, your own categories.',
            fit: _fit,
            isLocal: model.isLocal,
          ),
    ];
  }

  @override
  Future<List<ClassificationLabel>> classify(
    ClassificationRequest request,
  ) async {
    final input = request.input;
    if (input is! ClassificationTextInput) {
      throw const UnsupportedRequest(
        'Zero-shot models here classify text only. Pick an image model.',
      );
    }
    final labels = request.candidateLabels.isNotEmpty
        ? request.candidateLabels
        : defaultLabels[request.task] ?? const <String>[];

    final buffer = StringBuffer();
    await for (final event in _inner.generateText(
      TextRequest(
        modelId: request.modelId,
        systemPrompt: _systemPrompt,
        maxOutputTokens: _maxOutputTokens,
        messages: [
          ChatMessage(
            role: ChatRole.user,
            content: buildPrompt(
              task: request.task,
              labels: labels,
              text: input.text,
              topK: request.topK,
            ),
          ),
        ],
      ),
    )) {
      if (event is TextDelta) buffer.write(event.text);
    }

    final parsed = parseLabelJson(buffer.toString());
    if (parsed.isEmpty) {
      throw const ProviderFailure(
        'The model answered, but not with labels Aihubi could read.',
      );
    }
    return parsed.take(request.topK).toList();
  }

  static const _systemPrompt =
      'You are a precise text classifier. Reply with a single JSON object '
      'and nothing else.';

  /// The user prompt sent to the model. Public for tests.
  static String buildPrompt({
    required AiTask task,
    required List<String> labels,
    required String text,
    required int topK,
  }) {
    final goal = switch (task) {
      AiTask.sentiment => 'the sentiment of the text',
      AiTask.emotion => 'the emotions expressed in the text',
      AiTask.topic => 'the topic of the text',
      AiTask.language => 'the language the text is written in',
      AiTask.moderation => 'whether the text violates common safety policies',
      _ => 'the best labels for the text',
    };
    final labelRule = labels.isEmpty
        ? 'Choose short, lowercase labels yourself.'
        : 'Use only these labels: ${jsonEncode(labels)}.';

    return 'Classify $goal.\n'
        '$labelRule\n'
        'Return at most $topK labels, most likely first, each with a '
        'confidence between 0 and 1.\n'
        'Answer format: {"labels": [{"label": "...", "confidence": 0.0}]}\n\n'
        'Text:\n"""\n$text\n"""';
  }
}

/// Extracts `{"labels": [{"label", "confidence"}]}` from a model answer,
/// tolerating code fences and text around the JSON.
List<ClassificationLabel> parseLabelJson(String raw) {
  final start = raw.indexOf('{');
  final end = raw.lastIndexOf('}');
  if (start == -1 || end <= start) return const [];

  final json = tryDecodeJson(raw.substring(start, end + 1));
  final entries =
      jsonList(jsonPath(json, ['labels'])) ?? jsonList(json) ?? const [];

  final seen = <String>{};
  final result = <ClassificationLabel>[];
  for (final entry in entries) {
    final label = jsonString(jsonPath(entry, ['label']))?.trim();
    final confidence =
        jsonDouble(jsonPath(entry, ['confidence'])) ??
        jsonDouble(jsonPath(entry, ['score']));
    if (label == null || label.isEmpty || confidence == null) continue;
    if (!seen.add(label.toLowerCase())) continue;
    result.add(ClassificationLabel(label, confidence.clamp(0.0, 1.0)));
  }
  result.sort((a, b) => b.confidence.compareTo(a.confidence));
  return result;
}
