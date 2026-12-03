import 'dart:async';

import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:aihubi/features/text/domain/text_task_presets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final class ChatTurn {
  const ChatTurn({
    required this.role,
    required this.text,
    this.modelName,
    this.streaming = false,
    this.stopped = false,
  });

  final ChatRole role;
  final String text;

  /// Which model wrote an assistant turn.
  final String? modelName;
  final bool streaming;

  /// The user stopped this answer before it finished.
  final bool stopped;

  ChatTurn copyWith({String? text, bool? streaming, bool? stopped}) {
    return ChatTurn(
      role: role,
      text: text ?? this.text,
      modelName: modelName,
      streaming: streaming ?? this.streaming,
      stopped: stopped ?? this.stopped,
    );
  }
}

final class TextSessionState {
  const TextSessionState({
    this.task = AiTask.chat,
    this.modelKey,
    this.turns = const [],
    this.failure,
    this.inputTokens,
    this.outputTokens,
  });

  final AiTask task;

  /// The user's explicit model pick; null means "top ranked".
  final String? modelKey;
  final List<ChatTurn> turns;
  final AiFailure? failure;
  final int? inputTokens;
  final int? outputTokens;

  bool get isStreaming => turns.isNotEmpty && turns.last.streaming;

  TextSessionState copyWith({
    AiTask? task,
    String? modelKey,
    List<ChatTurn>? turns,
    AiFailure? failure,
    bool clearFailure = false,
    int? inputTokens,
    int? outputTokens,
  }) {
    return TextSessionState(
      task: task ?? this.task,
      modelKey: modelKey ?? this.modelKey,
      turns: turns ?? this.turns,
      failure: clearFailure ? null : failure ?? this.failure,
      inputTokens: inputTokens ?? this.inputTokens,
      outputTokens: outputTokens ?? this.outputTokens,
    );
  }
}

/// Runs a chat session against whichever text model is selected.
class TextSessionController extends Notifier<TextSessionState> {
  StreamSubscription<TextEvent>? _subscription;

  @override
  TextSessionState build() {
    ref.onDispose(() {
      _subscription?.cancel();
    });
    return const TextSessionState();
  }

  void selectTask(AiTask task) => state = state.copyWith(task: task);

  void selectModel(String key) => state = state.copyWith(modelKey: key);

  void dismissFailure() => state = state.copyWith(clearFailure: true);

  /// Sends [prompt] to [model] with the conversation so far.
  void send(String prompt, RankedModel model) {
    final text = prompt.trim();
    if (text.isEmpty || state.isStreaming) return;
    final provider = model.provider;
    if (provider is! TextProvider) return;

    final history = [
      ...state.turns.where((turn) => turn.text.isNotEmpty),
      ChatTurn(role: ChatRole.user, text: text),
    ];
    state = state.copyWith(
      clearFailure: true,
      turns: [
        ...history,
        ChatTurn(
          role: ChatRole.assistant,
          text: '',
          modelName: model.model.displayName,
          streaming: true,
        ),
      ],
    );

    final request = TextRequest(
      modelId: model.model.id,
      systemPrompt: TextTaskPresets.systemPromptFor(state.task),
      messages: [
        for (final turn in history)
          ChatMessage(role: turn.role, content: turn.text),
      ],
    );

    _subscription = provider
        .generateText(request)
        .listen(
          (event) {
            switch (event) {
              case TextDelta(:final text):
                _updateLast((turn) => turn.copyWith(text: turn.text + text));
              case TextDone(:final inputTokens, :final outputTokens):
                state = state.copyWith(
                  inputTokens: inputTokens,
                  outputTokens: outputTokens,
                );
            }
          },
          onError: (Object error) {
            _subscription = null;
            final failure = error is AiFailure
                ? error
                : const ProviderFailure('Something went wrong.');
            _finishLast(failure: failure);
          },
          onDone: () {
            _subscription = null;
            _finishLast();
          },
          cancelOnError: true,
        );
  }

  /// Stops the answer in progress and keeps what arrived so far.
  Future<void> stop() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
    if (!state.isStreaming) return;
    if (state.turns.last.text.isEmpty) {
      state = state.copyWith(turns: [...state.turns]..removeLast());
    } else {
      _updateLast((turn) => turn.copyWith(streaming: false, stopped: true));
    }
  }

  Future<void> clear() async {
    await stop();
    state = state.copyWith(turns: const [], clearFailure: true);
  }

  void _finishLast({AiFailure? failure}) {
    if (state.turns.isEmpty) return;
    final last = state.turns.last;
    final turns = [...state.turns];
    if (last.role == ChatRole.assistant && last.text.isEmpty) {
      turns.removeLast();
    } else {
      turns[turns.length - 1] = last.copyWith(streaming: false);
    }
    state = state.copyWith(turns: turns, failure: failure);
  }

  void _updateLast(ChatTurn Function(ChatTurn turn) update) {
    if (state.turns.isEmpty) return;
    final turns = [...state.turns];
    turns[turns.length - 1] = update(turns.last);
    state = state.copyWith(turns: turns);
  }
}

final textSessionProvider =
    NotifierProvider<TextSessionController, TextSessionState>(
      TextSessionController.new,
    );
