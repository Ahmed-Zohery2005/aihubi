import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';

const _provider = 'anthropic';

/// Anthropic models offered in the app. Ids follow
/// https://platform.claude.com/docs/en/models/overview.
abstract final class AnthropicCatalog {
  static const text = <AiModel>[
    AiModel(
      id: 'claude-fable-5-2',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Claude Fable 5.2',
      summary: 'Demanding reasoning and long-horizon work.',
      fit: {
        AiTask.reasoning: TaskFit.best,
        AiTask.writing: TaskFit.best,
        AiTask.coding: TaskFit.good,
      },
    ),
    AiModel(
      id: 'claude-opus-5-5',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Claude Opus 5.5',
      summary: 'Long-running coding and knowledge work.',
      fit: {
        AiTask.coding: TaskFit.best,
        AiTask.reasoning: TaskFit.best,
        AiTask.writing: TaskFit.good,
      },
    ),
    AiModel(
      id: 'claude-sonnet-5-5',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Claude Sonnet 5.5',
      summary: 'The best mix of speed and intelligence.',
      fit: {
        AiTask.chat: TaskFit.best,
        AiTask.writing: TaskFit.best,
        AiTask.coding: TaskFit.good,
        AiTask.summarizing: TaskFit.good,
        AiTask.translation: TaskFit.good,
      },
    ),
    AiModel(
      id: 'claude-haiku-5-5',
      providerId: _provider,
      capability: AiCapability.text,
      displayName: 'Claude Haiku 5.5',
      summary: 'Fast, for high-volume work like extraction and routing.',
      fit: {
        AiTask.summarizing: TaskFit.best,
        AiTask.translation: TaskFit.good,
        AiTask.chat: TaskFit.good,
      },
    ),
  ];

  static const zeroShotModelIds = {'claude-haiku-5-5', 'claude-sonnet-5-5'};

  /// Anthropic requires an explicit output budget.
  static const defaultMaxTokens = 8192;
}
