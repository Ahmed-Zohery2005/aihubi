import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';

final class VideoRequest {
  const VideoRequest({
    required this.modelId,
    required this.prompt,
    this.aspectRatio = VideoAspectRatio.landscape,
    this.durationSeconds,
    this.draft = false,
  });

  final String modelId;
  final String prompt;
  final VideoAspectRatio aspectRatio;

  /// Null lets the model choose.
  final int? durationSeconds;

  /// Prefer speed and cost over resolution, where the provider supports it.
  final bool draft;
}

/// A submitted generation. Video APIs are asynchronous: submit, then watch.
final class VideoJob {
  const VideoJob({
    required this.id,
    required this.providerId,
    required this.modelId,
  });

  final String id;
  final String providerId;
  final String modelId;
}

sealed class VideoJobStatus {
  const VideoJobStatus();

  bool get isTerminal => false;
}

final class VideoQueued extends VideoJobStatus {
  const VideoQueued();
}

final class VideoRunning extends VideoJobStatus {
  const VideoRunning({this.progress});

  /// 0..1 when the provider reports it.
  final double? progress;
}

final class VideoSucceeded extends VideoJobStatus {
  const VideoSucceeded(this.output);

  final VideoOutput output;

  @override
  bool get isTerminal => true;
}

final class VideoFailed extends VideoJobStatus {
  const VideoFailed(this.failure);

  final AiFailure failure;

  @override
  bool get isTerminal => true;
}

sealed class VideoOutput {
  const VideoOutput();
}

/// A video saved on this device.
final class VideoFile extends VideoOutput {
  const VideoFile({required this.path, this.mimeType = 'video/mp4'});

  final String path;
  final String mimeType;
}

/// Mock providers finish without producing a real file.
final class VideoPlaceholder extends VideoOutput {
  const VideoPlaceholder();
}

abstract interface class VideoProvider implements AiProvider {
  Future<List<AiModel>> listVideoModels();

  Future<VideoJob> submitVideo(VideoRequest request);

  /// Emits status updates until a terminal status ([VideoSucceeded] or
  /// [VideoFailed]), then closes. Cancelling stops polling; the remote job
  /// keeps running.
  Stream<VideoJobStatus> watchVideo(VideoJob job);
}
