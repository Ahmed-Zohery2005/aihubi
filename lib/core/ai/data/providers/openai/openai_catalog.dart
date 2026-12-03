import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';

const _provider = 'openai';

/// OpenAI models offered in the app. Ids follow
/// https://developers.openai.com/api/docs/models.
abstract final class OpenAiCatalog {
  static const text = <AiModel>[
    AiModel(
      id: 'gpt-6.2-astra',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'GPT-6.2 Astra',
      summary: 'Frontier model for the hardest reasoning and coding work.',
      fit: {
        AiTask.reasoning: TaskFit.best,
        AiTask.coding: TaskFit.best,
        AiTask.writing: TaskFit.good,
        AiTask.chat: TaskFit.good,
      },
    ),
    AiModel(
      id: 'gpt-6.2-sol',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'GPT-6.2 Sol',
      summary: 'Efficient everyday model for writing, coding and chat.',
      fit: {
        AiTask.chat: TaskFit.best,
        AiTask.writing: TaskFit.best,
        AiTask.coding: TaskFit.good,
        AiTask.reasoning: TaskFit.good,
        AiTask.summarizing: TaskFit.good,
        AiTask.translation: TaskFit.good,
      },
    ),
    AiModel(
      id: 'gpt-6-luna',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'GPT-6 Luna',
      summary: 'Most efficient model for high-volume, low-cost work.',
      fit: {
        AiTask.summarizing: TaskFit.best,
        AiTask.translation: TaskFit.good,
        AiTask.chat: TaskFit.good,
      },
    ),
    AiModel(
      id: 'gpt-6.1-terra',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'GPT-6.1 Terra',
      summary: 'Fast and efficient, tuned for visual reasoning.',
      fit: {AiTask.chat: TaskFit.good, AiTask.summarizing: TaskFit.good},
    ),
  ];

  static const classification = <AiModel>[
    AiModel(
      id: 'omni-moderation-latest',
      providerId: _provider,
      capability: AiCapability.classification,
      displayName: 'Omni Moderation',
      summary: 'Scores text and images against 13 safety categories.',
      fit: {AiTask.moderation: TaskFit.best},
      inputs: {ModelInput.text, ModelInput.image},
    ),
  ];

  static const zeroShotModelIds = {'gpt-6-luna', 'gpt-6.2-sol'};
}
