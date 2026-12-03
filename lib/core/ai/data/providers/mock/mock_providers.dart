import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';

const _mockBrand = ProviderBrand(
  monogram: 'M',
  shape: BrandShape.square,
  tone: BrandTone.ink,
);

/// Offline text provider that streams a canned reply word by word.
final class MockTextProvider implements TextProvider {
  MockTextProvider({this.wordDelay = const Duration(milliseconds: 35)});

  final Duration wordDelay;

  static const providerId = 'mock-text';

  static const model = AiModel(
    id: 'mock-echo',
    providerId: providerId,
    capability: AiCapability.text,
    displayName: 'Mock Echo',
    summary: 'Offline placeholder that echoes your prompt.',
    fit: {
      AiTask.chat: TaskFit.good,
      AiTask.writing: TaskFit.good,
      AiTask.coding: TaskFit.good,
      AiTask.reasoning: TaskFit.good,
      AiTask.summarizing: TaskFit.good,
      AiTask.translation: TaskFit.good,
    },
  );

  @override
  String get id => providerId;

  @override
  String get displayName => 'Mock text';

  @override
  ProviderBrand get brand => _mockBrand;

  @override
  ProviderCredential get credential => const NoCredential();

  @override
  bool get isMock => true;

  @override
  Future<List<AiModel>> listTextModels() async => const [model];

  @override
  Stream<TextEvent> generateText(TextRequest request) async* {
    final prompt = request.messages.isEmpty
        ? ''
        : request.messages.last.content.trim();
    final reply =
        'This is a mock reply, so no request left your device. '
        'You wrote: "$prompt"';
    final words = reply.split(' ');
    for (var i = 0; i < words.length; i++) {
      if (wordDelay > Duration.zero) await Future<void>.delayed(wordDelay);
      yield TextDelta(i == 0 ? words[i] : ' ${words[i]}');
    }
    yield TextDone(inputTokens: prompt.length ~/ 4, outputTokens: words.length);
  }
}

/// Video provider that walks through the job lifecycle without rendering.
final class MockVideoProvider implements VideoProvider {
  MockVideoProvider({this.stepDelay = const Duration(milliseconds: 700)});

  final Duration stepDelay;

  static const providerId = 'mock-video';

  static const model = AiModel(
    id: 'mock-reel',
    providerId: providerId,
    capability: AiCapability.video,
    displayName: 'Mock Reel',
    summary: 'Simulates a render so you can try the flow offline.',
    fit: {
      AiTask.cinematic: TaskFit.good,
      AiTask.quickDraft: TaskFit.good,
      AiTask.verticalClip: TaskFit.good,
    },
    video: VideoModelSpec(
      aspectRatios: [
        VideoAspectRatio.landscape,
        VideoAspectRatio.portrait,
        VideoAspectRatio.square,
      ],
      durationsSeconds: [4, 8],
      defaultDurationSeconds: 4,
    ),
  );

  var _counter = 0;

  @override
  String get id => providerId;

  @override
  String get displayName => 'Mock video';

  @override
  ProviderBrand get brand => _mockBrand;

  @override
  ProviderCredential get credential => const NoCredential();

  @override
  bool get isMock => true;

  @override
  Future<List<AiModel>> listVideoModels() async => const [model];

  @override
  Future<VideoJob> submitVideo(VideoRequest request) async {
    _counter++;
    return VideoJob(
      id: 'mock-$_counter',
      providerId: providerId,
      modelId: request.modelId,
    );
  }

  @override
  Stream<VideoJobStatus> watchVideo(VideoJob job) async* {
    yield const VideoQueued();
    for (final progress in [0.25, 0.5, 0.75, 1.0]) {
      if (stepDelay > Duration.zero) await Future<void>.delayed(stepDelay);
      yield VideoRunning(progress: progress);
    }
    yield const VideoSucceeded(VideoPlaceholder());
  }
}

/// Classifier that returns stable, input-derived scores.
final class MockClassificationProvider implements ClassificationProvider {
  static const providerId = 'mock-classifier';

  static const model = AiModel(
    id: 'mock-labeler',
    providerId: providerId,
    capability: AiCapability.classification,
    displayName: 'Mock Labeler',
    summary: 'Deterministic fake scores for trying the flow offline.',
    fit: {
      AiTask.sentiment: TaskFit.good,
      AiTask.topic: TaskFit.good,
      AiTask.emotion: TaskFit.good,
      AiTask.language: TaskFit.good,
      AiTask.moderation: TaskFit.good,
      AiTask.imageLabeling: TaskFit.good,
    },
    inputs: {ModelInput.text, ModelInput.image},
  );

  static const _fallbackLabels = ['alpha', 'beta', 'gamma'];

  @override
  String get id => providerId;

  @override
  String get displayName => 'Mock classifier';

  @override
  ProviderBrand get brand => _mockBrand;

  @override
  ProviderCredential get credential => const NoCredential();

  @override
  bool get isMock => true;

  @override
  Future<List<AiModel>> listClassificationModels() async => const [model];

  @override
  Future<List<ClassificationLabel>> classify(
    ClassificationRequest request,
  ) async {
    final labels = request.candidateLabels.isEmpty
        ? _fallbackLabels
        : request.candidateLabels;
    final seed = switch (request.input) {
      ClassificationTextInput(:final text) => text.hashCode,
      ClassificationImageInput(:final bytes) => bytes.length,
    };

    final raw = [
      for (var i = 0; i < labels.length; i++) ((seed + i * 7919) % 97) + 1,
    ];
    final total = raw.fold<int>(0, (sum, value) => sum + value);
    final result = [
      for (var i = 0; i < labels.length; i++)
        ClassificationLabel(labels[i], raw[i] / total),
    ]..sort((a, b) => b.confidence.compareTo(a.confidence));
    return result.take(request.topK).toList();
  }
}
