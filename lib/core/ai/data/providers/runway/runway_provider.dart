import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/data/http/provider_http.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:aihubi/core/storage/media_store.dart';
import 'package:http/http.dart' as http;

/// Runway's developer API: text-to-video tasks for Gen-4.5, Veo 3.1 and
/// Kling, polled until they finish.
final class RunwayProvider implements VideoProvider {
  RunwayProvider({
    required http.Client client,
    required this._credentials,
    required this._media,
    this.pollInterval = const Duration(seconds: 5),
  }) : _http = ProviderHttp(
         client,
         providerName: _name,
         credentialOwnerId: providerId,
       );

  static const providerId = 'runway';
  static const _name = 'Runway';
  static const _base = 'https://api.dev.runwayml.com/v1';
  static const _apiVersion = '2024-11-06';
  static const _maxTransientPollErrors = 3;

  /// Runway's polling guidance: no more than once every five seconds.
  static const _minPollInterval = Duration(seconds: 5);

  final CredentialStore _credentials;
  final MediaStore _media;
  final ProviderHttp _http;
  final Duration pollInterval;

  static const _models = <AiModel>[
    AiModel(
      id: 'gen4.5',
      providerId: providerId,
      capability: AiCapability.video,
      displayName: 'Runway Gen-4.5',
      summary: "Runway's flagship for controlled, cinematic motion.",
      fit: {AiTask.cinematic: TaskFit.best, AiTask.verticalClip: TaskFit.good},
      video: VideoModelSpec(
        aspectRatios: [VideoAspectRatio.landscape, VideoAspectRatio.portrait],
        durationsSeconds: [5, 8, 10],
        defaultDurationSeconds: 5,
      ),
    ),
    AiModel(
      id: 'veo3.1',
      providerId: providerId,
      capability: AiCapability.video,
      displayName: 'Veo 3.1 (via Runway)',
      summary: "Google's Veo with native audio, served by Runway.",
      fit: {AiTask.cinematic: TaskFit.best, AiTask.verticalClip: TaskFit.best},
      video: VideoModelSpec(
        aspectRatios: [VideoAspectRatio.landscape, VideoAspectRatio.portrait],
        durationsSeconds: [4, 6, 8],
        defaultDurationSeconds: 8,
      ),
    ),
    AiModel(
      id: 'veo3.1_fast',
      providerId: providerId,
      capability: AiCapability.video,
      displayName: 'Veo 3.1 Fast (via Runway)',
      summary: 'Cheaper, quicker Veo for drafts and iterations.',
      fit: {
        AiTask.quickDraft: TaskFit.best,
        AiTask.verticalClip: TaskFit.good,
      },
      video: VideoModelSpec(
        aspectRatios: [VideoAspectRatio.landscape, VideoAspectRatio.portrait],
        durationsSeconds: [4, 6, 8],
        defaultDurationSeconds: 4,
      ),
    ),
    AiModel(
      id: 'kling3.0_standard',
      providerId: providerId,
      capability: AiCapability.video,
      displayName: 'Kling 3.0 Standard (via Runway)',
      summary: 'Longer clips up to 15 s, including square format.',
      fit: {
        AiTask.quickDraft: TaskFit.good,
        AiTask.cinematic: TaskFit.good,
        AiTask.verticalClip: TaskFit.good,
      },
      video: VideoModelSpec(
        aspectRatios: [
          VideoAspectRatio.landscape,
          VideoAspectRatio.portrait,
          VideoAspectRatio.square,
        ],
        durationsSeconds: [5, 10, 15],
        defaultDurationSeconds: 5,
      ),
    ),
  ];

  /// Prompt length limits per model, in UTF-16 code units.
  static const _promptLimits = {
    'gen4.5': 1000,
    'veo3.1': 1000,
    'veo3.1_fast': 1000,
    'kling3.0_standard': 2500,
  };

  @override
  String get id => providerId;

  @override
  String get displayName => _name;

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'R',
    shape: BrandShape.square,
    tone: BrandTone.brand,
  );

  @override
  ProviderCredential get credential => const ApiKeyCredential(
    owner: providerId,
    ownerName: _name,
    consoleUrl: 'https://dev.runwayml.com/',
    keyPrefixHint: 'key_',
  );

  @override
  bool get isMock => false;

  Future<Map<String, String>> _headers() async {
    final key = await _credentials.readApiKey(providerId);
    if (key == null || key.isEmpty) {
      throw const MissingCredential(
        providerId,
        'Add your Runway API key to use this model.',
      );
    }
    return {'authorization': 'Bearer $key', 'x-runway-version': _apiVersion};
  }

  @override
  Future<List<AiModel>> listVideoModels() async => _models;

  static String _ratio(String modelId, VideoAspectRatio ratio) =>
      switch (ratio) {
        VideoAspectRatio.landscape => '1280:720',
        VideoAspectRatio.portrait => '720:1280',
        VideoAspectRatio.square =>
          modelId == 'kling3.0_standard' ? '960:960' : '1280:720',
      };

  @override
  Future<VideoJob> submitVideo(VideoRequest request) async {
    try {
      final limit = _promptLimits[request.modelId] ?? 1000;
      if (request.prompt.length > limit) {
        throw UnsupportedRequest(
          'This model accepts prompts up to $limit characters.',
        );
      }
      final headers = await _headers();
      final json = await _http.postJson(
        Uri.parse('$_base/text_to_video'),
        {
          'model': request.modelId,
          'promptText': request.prompt,
          'ratio': _ratio(request.modelId, request.aspectRatio),
          'duration': ?request.durationSeconds,
        },
        headers: headers,
      );
      final taskId = jsonString(jsonPath(json, ['id']));
      if (taskId == null) {
        throw const ProviderFailure('Runway did not return a task id.');
      }
      return VideoJob(
        id: taskId,
        providerId: providerId,
        modelId: request.modelId,
      );
    } catch (error) {
      throw _http.failureFromError(error);
    }
  }

  @override
  Stream<VideoJobStatus> watchVideo(VideoJob job) async* {
    final interval = pollInterval < _minPollInterval && pollInterval > Duration.zero
        ? _minPollInterval
        : pollInterval;
    try {
      final headers = await _headers();
      var transientErrors = 0;
      while (true) {
        final Object? task;
        try {
          task = await _http.getJson(
            Uri.parse('$_base/tasks/${Uri.encodeComponent(job.id)}'),
            headers: headers,
          );
          transientErrors = 0;
        } on NetworkFailure catch (failure) {
          transientErrors++;
          if (transientErrors >= _maxTransientPollErrors) {
            yield VideoFailed(failure);
            return;
          }
          await Future<void>.delayed(interval);
          continue;
        }

        switch (jsonString(jsonPath(task, ['status']))) {
          case 'PENDING' || 'THROTTLED':
            yield const VideoQueued();
          case 'RUNNING':
            yield VideoRunning(progress: jsonDouble(jsonPath(task, ['progress'])));
          case 'SUCCEEDED':
            final url = jsonString(jsonPath(task, ['output', 0]));
            if (url == null) {
              throw const ProviderFailure('Runway finished but sent no video.');
            }
            // Output URLs are pre-signed; the API key must not be sent there.
            final bytes = await _http.getBytes(Uri.parse(url));
            final path = await _media.saveVideo('runway_${job.id}', bytes);
            yield VideoSucceeded(VideoFile(path: path));
            return;
          case 'FAILED':
            final reason =
                jsonString(jsonPath(task, ['failure'])) ??
                jsonString(jsonPath(task, ['failureCode'])) ??
                'Runway could not generate this video.';
            yield VideoFailed(ProviderFailure(reason));
            return;
          case 'CANCELLED':
            yield const VideoFailed(
              ProviderFailure('The Runway task was cancelled.'),
            );
            return;
          default:
            yield const VideoQueued();
        }
        await Future<void>.delayed(interval);
      }
    } catch (error) {
      yield VideoFailed(_http.failureFromError(error));
    }
  }
}
