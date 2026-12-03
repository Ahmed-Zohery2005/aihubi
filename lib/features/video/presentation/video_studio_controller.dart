import 'dart:async';

import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One generation in this session.
final class VideoRun {
  const VideoRun({
    required this.id,
    required this.prompt,
    required this.modelName,
    required this.aspectRatio,
    required this.status,
  });

  final int id;
  final String prompt;
  final String modelName;
  final VideoAspectRatio aspectRatio;
  final VideoJobStatus status;

  VideoRun withStatus(VideoJobStatus status) => VideoRun(
    id: id,
    prompt: prompt,
    modelName: modelName,
    aspectRatio: aspectRatio,
    status: status,
  );
}

final class VideoStudioState {
  const VideoStudioState({
    this.task = AiTask.cinematic,
    this.modelKey,
    this.aspectRatio = VideoAspectRatio.landscape,
    this.durationSeconds,
    this.runs = const [],
    this.submitting = false,
    this.failure,
  });

  final AiTask task;
  final String? modelKey;

  /// The user's preferred ratio; models that lack it fall back to their own.
  final VideoAspectRatio aspectRatio;

  /// The user's preferred length; null uses the model default.
  final int? durationSeconds;

  /// Newest first.
  final List<VideoRun> runs;
  final bool submitting;
  final AiFailure? failure;

  /// The ratio that will actually be sent to [spec]'s model.
  VideoAspectRatio aspectFor(VideoModelSpec? spec) {
    final options = spec?.aspectRatios ?? const [VideoAspectRatio.landscape];
    return options.contains(aspectRatio) ? aspectRatio : options.first;
  }

  /// The duration that will actually be sent to [spec]'s model.
  int? durationFor(VideoModelSpec? spec) {
    if (spec == null || spec.durationsSeconds.isEmpty) return null;
    final wanted = durationSeconds;
    if (wanted != null && spec.durationsSeconds.contains(wanted)) return wanted;
    return spec.defaultDurationSeconds ?? spec.durationsSeconds.first;
  }

  VideoStudioState copyWith({
    AiTask? task,
    String? modelKey,
    VideoAspectRatio? aspectRatio,
    int? durationSeconds,
    List<VideoRun>? runs,
    bool? submitting,
    AiFailure? failure,
    bool clearFailure = false,
  }) {
    return VideoStudioState(
      task: task ?? this.task,
      modelKey: modelKey ?? this.modelKey,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      runs: runs ?? this.runs,
      submitting: submitting ?? this.submitting,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

/// Submits video jobs and follows them until they finish.
class VideoStudioController extends Notifier<VideoStudioState> {
  final _watchers = <int, StreamSubscription<VideoJobStatus>>{};
  var _nextRunId = 0;

  @override
  VideoStudioState build() {
    ref.onDispose(() {
      for (final watcher in _watchers.values) {
        watcher.cancel();
      }
      _watchers.clear();
    });
    return const VideoStudioState();
  }

  void selectTask(AiTask task) {
    final aspect = task == AiTask.verticalClip
        ? VideoAspectRatio.portrait
        : state.task == AiTask.verticalClip
        ? VideoAspectRatio.landscape
        : state.aspectRatio;
    state = state.copyWith(task: task, aspectRatio: aspect);
  }

  void selectModel(String key) => state = state.copyWith(modelKey: key);

  void setAspectRatio(VideoAspectRatio ratio) =>
      state = state.copyWith(aspectRatio: ratio);

  void setDuration(int seconds) =>
      state = state.copyWith(durationSeconds: seconds);

  void dismissFailure() => state = state.copyWith(clearFailure: true);

  void removeRun(int id) {
    unawaited(_watchers.remove(id)?.cancel());
    state = state.copyWith(
      runs: [
        for (final run in state.runs)
          if (run.id != id) run,
      ],
    );
  }

  Future<void> generate(String prompt, RankedModel model) async {
    final text = prompt.trim();
    final provider = model.provider;
    if (text.isEmpty || state.submitting || provider is! VideoProvider) return;

    final spec = model.model.video;
    final aspect = state.aspectFor(spec);
    state = state.copyWith(submitting: true, clearFailure: true);

    final VideoJob job;
    try {
      job = await provider.submitVideo(
        VideoRequest(
          modelId: model.model.id,
          prompt: text,
          aspectRatio: aspect,
          durationSeconds: state.durationFor(spec),
          draft: state.task == AiTask.quickDraft,
        ),
      );
    } on AiFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(submitting: false, failure: failure);
      return;
    }
    if (!ref.mounted) return;

    final runId = _nextRunId++;
    state = state.copyWith(
      submitting: false,
      runs: [
        VideoRun(
          id: runId,
          prompt: text,
          modelName: model.model.displayName,
          aspectRatio: aspect,
          status: const VideoQueued(),
        ),
        ...state.runs,
      ],
    );

    _watchers[runId] = provider
        .watchVideo(job)
        .listen(
          (status) => _updateRun(runId, status),
          onError: (Object error) => _updateRun(
            runId,
            VideoFailed(
              error is AiFailure
                  ? error
                  : const ProviderFailure('Lost track of this video job.'),
            ),
          ),
          onDone: () => _watchers.remove(runId),
          cancelOnError: true,
        );
  }

  void _updateRun(int id, VideoJobStatus status) {
    state = state.copyWith(
      runs: [
        for (final run in state.runs)
          if (run.id == id) run.withStatus(status) else run,
      ],
    );
    if (status.isTerminal) _watchers.remove(id);
  }
}

final videoStudioProvider =
    NotifierProvider<VideoStudioController, VideoStudioState>(
      VideoStudioController.new,
    );
