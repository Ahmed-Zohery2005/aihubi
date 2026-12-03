import 'dart:convert';

import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/data/http/provider_http.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:http/http.dart' as http;

enum _HfTask { textClassification, zeroShot, imageClassification }

/// Dedicated classifiers on Hugging Face Inference Providers (`hf-inference`).
final class HuggingFaceProvider implements ClassificationProvider {
  HuggingFaceProvider({
    required http.Client client,
    required this._credentials,
  }) : _http = ProviderHttp(
         client,
         providerName: _name,
         credentialOwnerId: providerId,
       );

  static const providerId = 'huggingface';
  static const _name = 'Hugging Face';
  static const _base = 'https://router.huggingface.co/hf-inference/models';

  final CredentialStore _credentials;
  final ProviderHttp _http;

  static const _models = <AiModel>[
    AiModel(
      id: 'distilbert/distilbert-base-uncased-finetuned-sst-2-english',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'DistilBERT SST-2',
      summary: 'Positive or negative sentiment for English text.',
      fit: {AiTask.sentiment: TaskFit.best},
    ),
    AiModel(
      id: 'cardiffnlp/twitter-roberta-base-sentiment-latest',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'Twitter RoBERTa Sentiment',
      summary: 'Negative, neutral or positive; tuned on social posts.',
      fit: {AiTask.sentiment: TaskFit.good},
    ),
    AiModel(
      id: 'ProsusAI/finbert',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'FinBERT',
      summary: 'Sentiment for financial news and reports.',
      fit: {AiTask.sentiment: TaskFit.good},
    ),
    AiModel(
      id: 'papluca/xlm-roberta-base-language-detection',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'XLM-RoBERTa Language ID',
      summary: 'Detects the language of a text (20 languages).',
      fit: {AiTask.language: TaskFit.best},
    ),
    AiModel(
      id: 'facebook/bart-large-mnli',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'BART Large MNLI',
      summary: 'Zero-shot: sorts English text into your own labels.',
      fit: {AiTask.topic: TaskFit.best},
    ),
    AiModel(
      id: 'MoritzLaurer/ModernBERT-large-zeroshot-v2.0',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'ModernBERT Zero-shot',
      summary: 'Zero-shot labels with a modern, efficient encoder.',
      fit: {AiTask.topic: TaskFit.good},
    ),
    AiModel(
      id: 'google/vit-base-patch16-224',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'ViT Base',
      summary: 'Recognizes 1,000 everyday object classes in images.',
      fit: {AiTask.imageLabeling: TaskFit.best},
      inputs: {ModelInput.image},
    ),
    AiModel(
      id: 'facebook/deit-base-distilled-patch16-224',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'DeiT Base',
      summary: 'Data-efficient image transformer for object classes.',
      fit: {AiTask.imageLabeling: TaskFit.good},
      inputs: {ModelInput.image},
    ),
    AiModel(
      id: 'Falconsai/nsfw_image_detection',
      providerId: providerId,
      capability: AiCapability.classification,
      displayName: 'NSFW Image Detector',
      summary: 'Flags explicit images as normal or nsfw.',
      fit: {AiTask.moderation: TaskFit.good},
      inputs: {ModelInput.image},
    ),
  ];

  static const _tasks = <String, _HfTask>{
    'facebook/bart-large-mnli': _HfTask.zeroShot,
    'MoritzLaurer/ModernBERT-large-zeroshot-v2.0': _HfTask.zeroShot,
    'google/vit-base-patch16-224': _HfTask.imageClassification,
    'facebook/deit-base-distilled-patch16-224': _HfTask.imageClassification,
    'Falconsai/nsfw_image_detection': _HfTask.imageClassification,
  };

  @override
  String get id => providerId;

  @override
  String get displayName => _name;

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'H',
    shape: BrandShape.circle,
    tone: BrandTone.accent,
  );

  @override
  ProviderCredential get credential => const ApiKeyCredential(
    owner: providerId,
    ownerName: _name,
    consoleUrl: 'https://huggingface.co/settings/tokens',
    keyPrefixHint: 'hf_',
  );

  @override
  bool get isMock => false;

  @override
  Future<List<AiModel>> listClassificationModels() async => _models;

  @override
  Future<List<ClassificationLabel>> classify(
    ClassificationRequest request,
  ) async {
    try {
      final key = await _credentials.readApiKey(providerId);
      if (key == null || key.isEmpty) {
        throw const MissingCredential(
          providerId,
          'Add your Hugging Face token to use this model.',
        );
      }
      final headers = {'authorization': 'Bearer $key'};
      final uri = Uri.parse('$_base/${request.modelId}');
      final task = _tasks[request.modelId] ?? _HfTask.textClassification;

      final Object? json = switch ((task, request.input)) {
        (_HfTask.imageClassification, ClassificationImageInput(:final bytes)) =>
          await _http.postJson(uri, {
            'inputs': base64Encode(bytes),
            'parameters': {'top_k': request.topK},
          }, headers: headers),
        (_HfTask.zeroShot, ClassificationTextInput(:final text)) =>
          await _http.postJson(uri, {
            'inputs': text,
            'parameters': {
              'candidate_labels': _requireLabels(request.candidateLabels),
              'multi_label': false,
            },
          }, headers: headers),
        (_HfTask.textClassification, ClassificationTextInput(:final text)) =>
          await _http.postJson(uri, {
            'inputs': text,
            'parameters': {'top_k': request.topK},
          }, headers: headers),
        _ => throw const UnsupportedRequest(
          'This model does not accept that kind of input.',
        ),
      };

      final labels = parseHuggingFaceLabels(json)
        ..sort((a, b) => b.confidence.compareTo(a.confidence));
      if (labels.isEmpty) {
        throw const ProviderFailure('Hugging Face returned no labels.');
      }
      return labels.take(request.topK).toList();
    } catch (error) {
      throw _http.failureFromError(error);
    }
  }

  static List<String> _requireLabels(List<String> labels) {
    final cleaned = labels.map((l) => l.trim()).where((l) => l.isNotEmpty);
    final unique = cleaned.toSet().toList();
    if (unique.length < 2) {
      throw const UnsupportedRequest(
        'Add at least two labels for zero-shot classification.',
      );
    }
    return unique;
  }
}

/// Reads the shapes Hugging Face returns for classification:
/// `[{label, score}]`, `[[{label, score}]]`, or `{labels: [], scores: []}`.
List<ClassificationLabel> parseHuggingFaceLabels(Object? json) {
  final result = <ClassificationLabel>[];

  void addEntry(Object? entry) {
    final label = jsonString(jsonPath(entry, ['label']));
    final score = jsonDouble(jsonPath(entry, ['score']));
    if (label != null && score != null) {
      result.add(ClassificationLabel(label, score.clamp(0.0, 1.0)));
    }
  }

  final list = jsonList(json);
  if (list != null) {
    for (final item in list) {
      final nested = jsonList(item);
      if (nested != null) {
        nested.forEach(addEntry);
      } else {
        addEntry(item);
      }
    }
    return result;
  }

  final labels = jsonList(jsonPath(json, ['labels']));
  final scores = jsonList(jsonPath(json, ['scores']));
  if (labels != null && scores != null) {
    for (var i = 0; i < labels.length && i < scores.length; i++) {
      final label = jsonString(labels[i]);
      final score = jsonDouble(scores[i]);
      if (label != null && score != null) {
        result.add(ClassificationLabel(label, score.clamp(0.0, 1.0)));
      }
    }
  }
  return result;
}
