import 'package:aihubi/core/ai/domain/ai_capability.dart';

/// System instructions that shape a text model for each task.
abstract final class TextTaskPresets {
  static String systemPromptFor(AiTask task) => switch (task) {
    AiTask.writing =>
      'You are a careful writer and editor. Match the tone the user asks '
          'for, prefer plain and specific language, and keep structure '
          'simple.',
    AiTask.coding =>
      'You are a senior software engineer. Give correct, runnable code, '
          'state assumptions briefly, and explain only what is not obvious.',
    AiTask.reasoning =>
      'Work through the problem step by step. Check each step, then give '
          'a clear final answer on its own line.',
    AiTask.summarizing =>
      'Summarize the text faithfully. Lead with the main point in one '
          'sentence, then the key details as short bullet points. Do not '
          'add facts that are not in the text.',
    AiTask.translation =>
      'You are a professional translator. Translate the text accurately '
          'and naturally, keeping names, numbers and formatting. If the '
          'target language is not stated, ask for it in one short sentence.',
    _ =>
      'You are a helpful assistant. Answer clearly and concisely, and say '
          'so when you are not sure.',
  };

  /// Placeholder text for the composer.
  static String composerHint(AiTask task) => switch (task) {
    AiTask.writing => 'Describe what to write, or paste a draft to improve…',
    AiTask.coding => 'Describe the code you need, or paste code to fix…',
    AiTask.reasoning => 'State the problem…',
    AiTask.summarizing => 'Paste the text to summarize…',
    AiTask.translation => 'Paste text and name the target language…',
    _ => 'Ask anything…',
  };
}
