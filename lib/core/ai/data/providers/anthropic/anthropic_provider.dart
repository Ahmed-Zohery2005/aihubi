import 'package:aihubi/core/ai/data/http/cancellable_stream.dart';
import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/data/http/provider_http.dart';
import 'package:aihubi/core/ai/data/http/stream_parsers.dart';
import 'package:aihubi/core/ai/data/providers/anthropic/anthropic_catalog.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:http/http.dart' as http;

/// Anthropic through the Messages API with server-sent events.
final class AnthropicProvider implements TextProvider {
  AnthropicProvider({
    required http.Client client,
    required this._credentials,
  }) : _http = ProviderHttp(
         client,
         providerName: _name,
         credentialOwnerId: providerId,
       );

  static const providerId = 'anthropic';
  static const _name = 'Anthropic';
  static const _endpoint = 'https://api.anthropic.com/v1/messages';
  static const _apiVersion = '2023-06-01';

  final CredentialStore _credentials;
  final ProviderHttp _http;

  @override
  String get id => providerId;

  @override
  String get displayName => _name;

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'A',
    shape: BrandShape.triangle,
    tone: BrandTone.brand,
  );

  @override
  ProviderCredential get credential => const ApiKeyCredential(
    owner: providerId,
    ownerName: _name,
    consoleUrl: 'https://platform.claude.com/settings/keys',
    keyPrefixHint: 'sk-ant-',
  );

  @override
  bool get isMock => false;

  @override
  Future<List<AiModel>> listTextModels() async => AnthropicCatalog.text;

  @override
  Stream<TextEvent> generateText(TextRequest request) {
    return cancellableStream<TextEvent>(
      mapError: _http.failureFromError,
      produce: (token, emit) async {
        final key = await _credentials.readApiKey(providerId);
        if (key == null || key.isEmpty) {
          throw const MissingCredential(
            providerId,
            'Add your Anthropic API key to use this model.',
          );
        }

        final body = <String, Object?>{
          'model': request.modelId,
          'max_tokens':
              request.maxOutputTokens ?? AnthropicCatalog.defaultMaxTokens,
          'stream': true,
          'messages': [
            for (final message in request.messages)
              {
                'role': message.role == ChatRole.user ? 'user' : 'assistant',
                'content': message.content,
              },
          ],
          if (request.systemPrompt != null) 'system': request.systemPrompt,
          if (request.temperature != null) 'temperature': request.temperature,
        };

        final response = await _http.openStream(
          Uri.parse(_endpoint),
          body: body,
          headers: {'x-api-key': key, 'anthropic-version': _apiVersion},
          abortTrigger: token.whenCancelled,
        );

        int? inputTokens;
        int? outputTokens;
        var producedText = false;
        await for (final event in parseSse(response.stream)) {
          if (token.isCancelled) return;
          final json = tryDecodeJson(event.data);
          final type = jsonString(jsonPath(json, ['type'])) ?? event.event;
          switch (type) {
            case 'message_start':
              inputTokens = jsonInt(
                jsonPath(json, ['message', 'usage', 'input_tokens']),
              );
            case 'content_block_delta':
              if (jsonString(jsonPath(json, ['delta', 'type'])) ==
                  'text_delta') {
                final text = jsonString(jsonPath(json, ['delta', 'text']));
                if (text != null && text.isNotEmpty) {
                  producedText = true;
                  emit(TextDelta(text));
                }
              }
            case 'message_delta':
              outputTokens =
                  jsonInt(jsonPath(json, ['usage', 'output_tokens'])) ??
                  outputTokens;
              final stopReason = jsonString(
                jsonPath(json, ['delta', 'stop_reason']),
              );
              if (stopReason == 'refusal' && !producedText) {
                throw const ContentBlocked(
                  'Claude declined to answer this request.',
                );
              }
            case 'error':
              final kind = jsonString(jsonPath(json, ['error', 'type']));
              final message =
                  jsonString(jsonPath(json, ['error', 'message'])) ??
                  'Anthropic reported an error.';
              throw kind == 'rate_limit_error'
                  ? RateLimited(message)
                  : ProviderFailure(message);
          }
        }
        emit(TextDone(inputTokens: inputTokens, outputTokens: outputTokens));
      },
    );
  }
}
