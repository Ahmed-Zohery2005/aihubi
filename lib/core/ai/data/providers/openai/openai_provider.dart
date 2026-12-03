import 'dart:convert';

import 'package:aihubi/core/ai/data/http/cancellable_stream.dart';
import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/data/http/provider_http.dart';
import 'package:aihubi/core/ai/data/http/stream_parsers.dart';
import 'package:aihubi/core/ai/data/providers/openai/openai_catalog.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:http/http.dart' as http;

/// OpenAI: streaming text through the Responses API, and the moderation
/// endpoint as a classifier.
final class OpenAiProvider implements TextProvider, ClassificationProvider {
  OpenAiProvider({
    required http.Client client,
    required this._credentials,
  }) : _http = ProviderHttp(
         client,
         providerName: _name,
         credentialOwnerId: providerId,
       );

  static const providerId = 'openai';
  static const _name = 'OpenAI';
  static const _base = 'https://api.openai.com/v1';

  final CredentialStore _credentials;
  final ProviderHttp _http;

  @override
  String get id => providerId;

  @override
  String get displayName => _name;

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'O',
    shape: BrandShape.hexagon,
    tone: BrandTone.ink,
  );

  @override
  ProviderCredential get credential => const ApiKeyCredential(
    owner: providerId,
    ownerName: _name,
    consoleUrl: 'https://platform.openai.com/api-keys',
    keyPrefixHint: 'sk-',
  );

  @override
  bool get isMock => false;

  Future<Map<String, String>> _headers() async {
    final key = await _credentials.readApiKey(providerId);
    if (key == null || key.isEmpty) {
      throw const MissingCredential(
        providerId,
        'Add your OpenAI API key to use this model.',
      );
    }
    return {'authorization': 'Bearer $key'};
  }

  // ---------------------------------------------------------------- text

  @override
  Future<List<AiModel>> listTextModels() async => OpenAiCatalog.text;

  @override
  Stream<TextEvent> generateText(TextRequest request) {
    return cancellableStream<TextEvent>(
      mapError: _http.failureFromError,
      produce: (token, emit) async {
        final headers = await _headers();
        final body = <String, Object?>{
          'model': request.modelId,
          'stream': true,
          'store': false,
          'input': [
            for (final message in request.messages)
              {
                'role': message.role == ChatRole.user ? 'user' : 'assistant',
                'content': message.content,
              },
          ],
          if (request.systemPrompt != null) 'instructions': request.systemPrompt,
          if (request.maxOutputTokens != null)
            'max_output_tokens': request.maxOutputTokens,
          if (request.temperature != null) 'temperature': request.temperature,
        };

        final response = await _http.openStream(
          Uri.parse('$_base/responses'),
          body: body,
          headers: headers,
          abortTrigger: token.whenCancelled,
        );

        int? inputTokens;
        int? outputTokens;
        await for (final event in parseSse(response.stream)) {
          if (token.isCancelled) return;
          if (event.data == '[DONE]') break;
          final json = tryDecodeJson(event.data);
          final type = jsonString(jsonPath(json, ['type'])) ?? event.event;
          switch (type) {
            case 'response.output_text.delta' || 'response.refusal.delta':
              final text = jsonString(jsonPath(json, ['delta']));
              if (text != null && text.isNotEmpty) emit(TextDelta(text));
            case 'response.completed' || 'response.incomplete':
              inputTokens = jsonInt(
                jsonPath(json, ['response', 'usage', 'input_tokens']),
              );
              outputTokens = jsonInt(
                jsonPath(json, ['response', 'usage', 'output_tokens']),
              );
              final reason = jsonString(
                jsonPath(json, ['response', 'incomplete_details', 'reason']),
              );
              if (reason == 'content_filter') {
                throw const ContentBlocked(
                  'OpenAI stopped this answer for safety reasons.',
                );
              }
            case 'response.failed':
              throw ProviderFailure(
                jsonString(
                      jsonPath(json, ['response', 'error', 'message']),
                    ) ??
                    'OpenAI could not finish this answer.',
              );
            case 'error':
              throw ProviderFailure(
                jsonString(jsonPath(json, ['message'])) ??
                    jsonString(jsonPath(json, ['error', 'message'])) ??
                    'OpenAI reported an error.',
              );
          }
        }
        emit(TextDone(inputTokens: inputTokens, outputTokens: outputTokens));
      },
    );
  }

  // ------------------------------------------------------- classification

  @override
  Future<List<AiModel>> listClassificationModels() async =>
      OpenAiCatalog.classification;

  @override
  Future<List<ClassificationLabel>> classify(
    ClassificationRequest request,
  ) async {
    try {
      final headers = await _headers();
      final Object input = switch (request.input) {
        ClassificationTextInput(:final text) => text,
        ClassificationImageInput(:final bytes, :final mimeType) => [
          {
            'type': 'image_url',
            'image_url': {'url': 'data:$mimeType;base64,${base64Encode(bytes)}'},
          },
        ],
      };
      final json = await _http.postJson(
        Uri.parse('$_base/moderations'),
        {'model': request.modelId, 'input': input},
        headers: headers,
      );

      final result = jsonPath(json, ['results', 0]);
      final scores = jsonMap(jsonPath(result, ['category_scores']));
      if (scores == null) {
        throw const ProviderFailure('OpenAI returned no moderation scores.');
      }
      final labels = <ClassificationLabel>[
        for (final entry in scores.entries)
          if (jsonDouble(entry.value) case final score?)
            ClassificationLabel(entry.key, score.clamp(0.0, 1.0)),
      ]..sort((a, b) => b.confidence.compareTo(a.confidence));

      final flagged = jsonBool(jsonPath(result, ['flagged'])) ?? false;
      if (!flagged) {
        final highest = labels.isEmpty ? 0.0 : labels.first.confidence;
        labels.insert(0, ClassificationLabel('no policy issue', 1 - highest));
      }
      return labels.take(request.topK).toList();
    } catch (error) {
      throw _http.failureFromError(error);
    }
  }
}
