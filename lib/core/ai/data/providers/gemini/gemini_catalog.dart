import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';

const _provider = 'gemini';

/// Gemini models offered in the app. Ids follow
/// https://ai.google.dev/gemini-api/docs/models.
abstract final class GeminiCatalog {
  static const text = <AiModel>[
    AiModel(
      id: 'gemini-4-argon',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Gemini 4 Argon',
      summary: 'Flagship reasoning model with a 1M-token context.',
      fit: {
        AiTask.reasoning: TaskFit.best,
        AiTask.coding: TaskFit.good,
        AiTask.writing: TaskFit.good,
        AiTask.summarizing: TaskFit.good,
      },
    ),
    AiModel(
      id: 'gemini-3.8-flash',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Gemini 3.8 Flash',
      summary: 'Fast and sharp; strong at long software tasks.',
      fit: {
        AiTask.coding: TaskFit.best,
        AiTask.chat: TaskFit.best,
        AiTask.reasoning: TaskFit.good,
        AiTask.writing: TaskFit.good,
        AiTask.translation: TaskFit.good,
      },
    ),
    AiModel(
      id: 'gemini-3.6-flash',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Gemini 3.6 Flash',
      summary: 'Previous-generation Flash for everyday tasks.',
      fit: {
        AiTask.chat: TaskFit.good,
        AiTask.summarizing: TaskFit.good,
        AiTask.translation: TaskFit.good,
      },
    ),
    AiModel(
      id: 'gemini-3.5-flash-lite',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Gemini 3.5 Flash-Lite',
      summary: 'Fastest and cheapest; built for high volume.',
      fit: {
        AiTask.summarizing: TaskFit.best,
        AiTask.translation: TaskFit.best,
        AiTask.chat: TaskFit.good,
      },
    ),
  ];

  static const video = <AiModel>[
    AiModel(
      id: 'gemini-omni-1.2-flash',
      providerId: _provider,
      capability: AiCapability.video,
      displayName: 'Gemini Omni 1.2 Flash',
      summary: 'Video with native audio, clips up to 15 seconds.',
      fit: {
        AiTask.cinematic: TaskFit.best,
        AiTask.verticalClip: TaskFit.best,
        AiTask.quickDraft: TaskFit.best,
      },
      video: VideoModelSpec(
        aspectRatios: [VideoAspectRatio.landscape, VideoAspectRatio.portrait],
        durationsSeconds: [4, 6, 8, 10, 15],
        defaultDurationSeconds: 8,
      ),
    ),
  ];

  /// Text models reused for zero-shot classification.
  static const zeroShotModelIds = {'gemini-3.5-flash-lite', 'gemini-3.8-flash'};
}
