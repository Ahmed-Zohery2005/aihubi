import 'package:aihubi/core/ai/domain/ai_capability.dart';

/// Kinds of input a model accepts.
enum ModelInput { text, image }

enum VideoAspectRatio { landscape, portrait, square }

/// Generation options a video model supports.
final class VideoModelSpec {
  const VideoModelSpec({
    required this.aspectRatios,
    this.durationsSeconds = const [],
    this.defaultDurationSeconds,
  });

  final List<VideoAspectRatio> aspectRatios;

  /// Selectable clip lengths. Empty when the model picks the length itself.
  final List<int> durationsSeconds;
  final int? defaultDurationSeconds;
}

/// A model offered by a provider, with the tasks it is recommended for.
final class AiModel {
  const AiModel({
    required this.id,
    required this.providerId,
    required this.capability,
    required this.displayName,
    required this.summary,
    required this.fit,
    this.inputs = const {ModelInput.text},
    this.video,
    this.isLocal = false,
  });

  /// The id sent to the provider's API.
  final String id;

  /// The [AiProvider.id] that serves this model.
  final String providerId;
  final AiCapability capability;
  final String displayName;

  /// One line on what the model is good at.
  final String summary;
  final Map<AiTask, TaskFit> fit;
  final Set<ModelInput> inputs;
  final VideoModelSpec? video;

  /// Runs on the user's own machine.
  final bool isLocal;

  /// Unique across all providers.
  String get key => '$providerId/$id';

  TaskFit? fitFor(AiTask task) => fit[task];

  bool accepts(ModelInput input) => inputs.contains(input);

  @override
  bool operator ==(Object other) => other is AiModel && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
