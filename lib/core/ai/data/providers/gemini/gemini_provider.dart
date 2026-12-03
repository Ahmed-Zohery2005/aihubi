import 'dart:convert';

import 'package:aihubi/core/ai/data/http/cancellable_stream.dart';
import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/data/http/provider_http.dart';
import 'package:aihubi/core/ai/data/http/stream_parsers.dart';
import 'package:aihubi/core/ai/data/providers/gemini/gemini_catalog.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:aihubi/core/storage/media_store.dart';
import 'package:http/http.dart' as http;

/// Google Gemini through the Interactions API: streaming text, and video
/// generation with Gemini Omni as background interactions.
final class GeminiProvider implements TextProvider, VideoProvider {
  GeminiProvider({
    required http.Client client,
    required this._credentials,
    required this._media,
    this.pollInterval = const Duration(seconds: 5),
  }) : _http = ProviderHttp(
         client,
         providerName: _name,
         credentialOwnerId: providerId,
       );

  static const providerId = 'gemini';
  static const _name = 'Google Gemini';
  static const _base = 'https://generativelanguage.googleapis.com/v1beta';
  static const _apiRevision = '2026-05-20';
  static const _maxTransientPollErrors = 3;

  final CredentialStore _credentials;
  final MediaStore _media;
  final ProviderHttp _http;
  final Duration pollInterval;

  /// Interactions that finished synchronously at submit time.
  final _finished = <String, Object?>{};

  @override
  String get id => providerId;

  @override
  String get displayName => _name;

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'G',
    shape: BrandShape.diamond,
    tone: BrandTone.accent,
  );

  @override
  ProviderCredential get credential => const ApiKeyCredential(
    owner: providerId,
    ownerName: _name,
    consoleUrl: 'https://aistudio.google.com/apikey',
    keyPrefixHint: 'AIza',
  );

  @override
  bool get isMock => false;

  Future<Map<String, String>> _headers() async {
    final key = await _credentials.readApiKey(providerId);
    if (key == null || key.isEmpty) {
      throw const MissingCredential(
        providerId,
        'Add your Google Gemini API key to use this model.',
      );
    }
    return {'x-goog-api-key': key, 'api-revision': _apiRevision};
  }

  // ---------------------------------------------------------------- text

  @override
  Future<List<AiModel>> listTextModels() async => GeminiCatalog.text;

  @override
  Stream<TextEvent> generateText(TextRequest request) {
    return cancellableStream<TextEvent>(
      mapError: _http.failureFromError,
      produce: (token, emit) async {
        final headers = await _headers();
        final generationConfig = <String, Object?>{
          if (request.maxOutputTokens != null)
            'max_output_tokens': request.maxOutputTokens,
          if (request.temperature != null) 'temperature': request.temperature,
        };
        final body = <String, Object?>{
          'model': request.modelId,
          'stream': true,
          'store': false,
          'input': [
            for (final message in request.messages)
              {
                'type': message.role == ChatRole.user
                    ? 'user_input'
                    : 'model_output',
                'content': [
                  {'type': 'text', 'text': message.content},
                ],
              },
          ],
          if (request.systemPrompt != null)
            'system_instruction': request.systemPrompt,
          if (generationConfig.isNotEmpty) 'generation_config': generationConfig,
        };

        final response = await _http.openStream(
          Uri.parse('$_base/interactions?alt=sse'),
          body: body,
          headers: headers,
          abortTrigger: token.whenCancelled,
        );

        int? inputTokens;
        int? outputTokens;
        await for (final event in parseSse(response.stream)) {
          if (token.isCancelled) return;
          final json = tryDecodeJson(event.data);
          final type = jsonString(jsonPath(json, ['event_type'])) ?? event.event;
          switch (type) {
            case 'step.delta' || 'content.delta':
              if (jsonString(jsonPath(json, ['delta', 'type'])) == 'text') {
                final text = jsonString(jsonPath(json, ['delta', 'text']));
                if (text != null && text.isNotEmpty) emit(TextDelta(text));
              }
            case 'interaction.completed' || 'interaction.complete':
              final interaction = jsonPath(json, ['interaction']);
              final status = jsonString(jsonPath(interaction, ['status']));
              if (status == 'failed' || status == 'cancelled') {
                throw ProviderFailure(
                  _errorOf(interaction) ?? 'Gemini could not finish this answer.',
                );
              }
              inputTokens = jsonInt(
                jsonPath(interaction, ['usage', 'total_input_tokens']),
              );
              outputTokens = jsonInt(
                jsonPath(interaction, ['usage', 'total_output_tokens']),
              );
            case 'error':
              throw ProviderFailure(
                jsonString(jsonPath(json, ['error', 'message'])) ??
                    'Gemini reported an error.',
              );
          }
        }
        emit(TextDone(inputTokens: inputTokens, outputTokens: outputTokens));
      },
    );
  }

  // ---------------------------------------------------------------- video

  @override
  Future<List<AiModel>> listVideoModels() async => GeminiCatalog.video;

  @override
  Future<VideoJob> submitVideo(VideoRequest request) async {
    try {
      final headers = await _headers();
      final duration = request.durationSeconds;
      final prompt = duration == null
          ? request.prompt
          : '${request.prompt.trim()}\n\nClip length: $duration seconds.';
      final body = <String, Object?>{
        'model': request.modelId,
        'input': prompt,
        'background': true,
        'response_format': {
          'type': 'video',
          'aspect_ratio': request.aspectRatio == VideoAspectRatio.portrait
              ? '9:16'
              : '16:9',
          'resolution': request.draft ? '360p' : '720p',
        },
      };
      final uri = Uri.parse('$_base/interactions');

      Object? json;
      try {
        json = await _http.postJson(uri, body, headers: headers);
      } on UnsupportedRequest catch (failure) {
        // Some models only run synchronously; retry without background.
        if (!failure.message.toLowerCase().contains('background')) rethrow;
        body.remove('background');
        json = await _http.postJson(
          uri,
          body,
          headers: headers,
          timeout: ProviderHttp.downloadTimeout,
        );
      }

      final interactionId = jsonString(jsonPath(json, ['id']));
      if (interactionId == null) {
        throw const ProviderFailure('Gemini did not return a job id.');
      }
      if (_isTerminal(jsonString(jsonPath(json, ['status'])))) {
        _finished[interactionId] = json;
      }
      return VideoJob(
        id: interactionId,
        providerId: providerId,
        modelId: request.modelId,
      );
    } catch (error) {
      throw _http.failureFromError(error);
    }
  }

  @override
  Stream<VideoJobStatus> watchVideo(VideoJob job) async* {
    try {
      final headers = await _headers();
      yield const VideoRunning();

      var interaction = _finished.remove(job.id);
      var transientErrors = 0;
      while (!_isTerminal(jsonString(jsonPath(interaction, ['status'])))) {
        await Future<void>.delayed(pollInterval);
        try {
          interaction = await _http.getJson(
            Uri.parse('$_base/interactions/${Uri.encodeComponent(job.id)}'),
            headers: headers,
          );
          transientErrors = 0;
        } on NetworkFailure catch (failure) {
          transientErrors++;
          if (transientErrors >= _maxTransientPollErrors) {
            yield VideoFailed(failure);
            return;
          }
        }
      }

      final status = jsonString(jsonPath(interaction, ['status']));
      if (status != 'completed') {
        yield VideoFailed(
          ProviderFailure(
            _errorOf(interaction) ?? 'Gemini ended the job with status $status.',
          ),
        );
        return;
      }

      final bytes = await _videoBytes(interaction, headers);
      final path = await _media.saveVideo('gemini_${job.id}', bytes);
      yield VideoSucceeded(VideoFile(path: path));
    } catch (error) {
      yield VideoFailed(_http.failureFromError(error));
    }
  }

  Future<List<int>> _videoBytes(
    Object? interaction,
    Map<String, String> headers,
  ) async {
    final steps = jsonList(jsonPath(interaction, ['steps'])) ?? const [];
    for (final step in steps) {
      if (jsonString(jsonPath(step, ['type'])) != 'model_output') continue;
      final content = jsonList(jsonPath(step, ['content'])) ?? const [];
      for (final item in content) {
        if (jsonString(jsonPath(item, ['type'])) != 'video') continue;
        final data = jsonString(jsonPath(item, ['data']));
        if (data != null && data.isNotEmpty) return base64Decode(data);
        final uri = jsonString(jsonPath(item, ['uri']));
        if (uri != null && uri.isNotEmpty) {
          return _http.getBytes(_downloadUri(uri), headers: headers);
        }
      }
    }
    throw const ProviderFailure('Gemini finished but returned no video.');
  }

  Uri _downloadUri(String uri) {
    final match = RegExp(r'files/([^/:?]+)').firstMatch(uri);
    if (match != null) {
      return Uri.parse('$_base/files/${match.group(1)}:download?alt=media');
    }
    return Uri.parse(uri);
  }

  static bool _isTerminal(String? status) =>
      status == 'completed' ||
      status == 'failed' ||
      status == 'cancelled' ||
      status == 'incomplete' ||
      status == 'requires_action';

  static String? _errorOf(Object? interaction) =>
      jsonString(jsonPath(interaction, ['error', 'message'])) ??
      jsonString(jsonPath(interaction, ['error']));
}
