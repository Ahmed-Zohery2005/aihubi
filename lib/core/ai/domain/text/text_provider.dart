import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';

enum ChatRole { user, assistant }

final class ChatMessage {
  const ChatMessage({required this.role, required this.content});

  final ChatRole role;
  final String content;
}

final class TextRequest {
  const TextRequest({
    required this.modelId,
    required this.messages,
    this.systemPrompt,
    this.maxOutputTokens,
    this.temperature,
  });

  final String modelId;

  /// The conversation so far, oldest first. The last message is the user's.
  final List<ChatMessage> messages;
  final String? systemPrompt;
  final int? maxOutputTokens;

  /// Left null by default: several current models ignore or reject it.
  final double? temperature;
}

sealed class TextEvent {
  const TextEvent();
}

/// A chunk of generated text.
final class TextDelta extends TextEvent {
  const TextDelta(this.text);

  final String text;
}

/// Generation finished. Token counts are null when the provider omits them.
final class TextDone extends TextEvent {
  const TextDone({this.inputTokens, this.outputTokens});

  final int? inputTokens;
  final int? outputTokens;
}

abstract interface class TextProvider implements AiProvider {
  Future<List<AiModel>> listTextModels();

  /// Emits zero or more [TextDelta] events, then exactly one [TextDone], then
  /// closes. Errors arrive as [AiFailure] only. Cancelling the subscription
  /// aborts the underlying request.
  Stream<TextEvent> generateText(TextRequest request);
}
