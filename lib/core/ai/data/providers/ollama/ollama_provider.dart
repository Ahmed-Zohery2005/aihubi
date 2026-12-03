import 'package:aihubi/core/ai/data/http/cancellable_stream.dart';
import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/data/http/provider_http.dart';
import 'package:aihubi/core/ai/data/http/stream_parsers.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:http/http.dart' as http;

/// Local models served by Ollama. The model list comes from the server, so
/// whatever the user has pulled shows up automatically.
final class OllamaProvider implements TextProvider, ConnectionTester {
  OllamaProvider({
    required http.Client client,
    required this._credentials,
  }) : _http = ProviderHttp(client, providerName: _name, credentialOwnerId: null);

  static const providerId = 'ollama';
  static const _name = 'Ollama';
  static const defaultEndpoint = 'http://localhost:11434';
  static const _listTimeout = Duration(seconds: 8);

  final CredentialStore _credentials;
  final ProviderHttp _http;

  @override
  String get id => providerId;

  @override
  String get displayName => _name;

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'L',
    shape: BrandShape.ring,
    tone: BrandTone.ink,
  );

  @override
  ProviderCredential get credential => const EndpointCredential(
    owner: providerId,
    ownerName: 'Ollama (local)',
    defaultEndpoint: defaultEndpoint,
  );

  @override
  bool get isMock => false;

  /// The saved address, or null when the user never set one.
  Future<String?> _savedEndpoint() async {
    final stored = await _credentials.readEndpoint(providerId);
    return (stored == null || stored.trim().isEmpty) ? null : stored.trim();
  }

  Future<String> _endpoint() async {
    final value = await _savedEndpoint() ?? defaultEndpoint;
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }

  @override
  Future<List<AiModel>> listTextModels() async {
    final configured = await _savedEndpoint() != null;
    try {
      return await _fetchModels();
    } on NetworkFailure {
      // Stay quiet for people who never set Ollama up; explain otherwise.
      if (!configured) return const [];
      rethrow;
    }
  }

  @override
  Future<String> testConnection() async {
    final models = await _fetchModels();
    return models.isEmpty
        ? 'Connected, but no models are installed. Try `ollama pull`.'
        : 'Connected · ${models.length} local models';
  }

  Future<List<AiModel>> _fetchModels() async {
    final endpoint = await _endpoint();
    final Object? json;
    try {
      json = await _http.getJson(
        Uri.parse('$endpoint/api/tags'),
        timeout: _listTimeout,
      );
    } on NetworkFailure {
      throw NetworkFailure(
        "Ollama isn't reachable at $endpoint. Start it with `ollama serve`, "
        'or set the address in Providers.',
      );
    }

    final models = jsonList(jsonPath(json, ['models'])) ?? const [];
    return [
      for (final entry in models)
        if (jsonString(jsonPath(entry, ['name'])) case final name?)
          AiModel(
            id: name,
            providerId: providerId,
            capability: AiCapability.text,
            displayName: name,
            summary: _summaryFor(entry),
            fit: fitForLocalModel(name),
            isLocal: true,
          ),
    ];
  }

  static String _summaryFor(Object? entry) {
    final size = jsonString(jsonPath(entry, ['details', 'parameter_size']));
    final family = jsonString(jsonPath(entry, ['details', 'family']));
    final parts = [?size, ?family];
    return parts.isEmpty
        ? 'Runs on your machine.'
        : 'Runs on your machine · ${parts.join(' ')}';
  }

  /// Rough task fit from the model's name. Local models are never marked
  /// "best" for general tasks, since their quality varies widely.
  static Map<AiTask, TaskFit> fitForLocalModel(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('coder') || lower.contains('code')) {
      return const {AiTask.coding: TaskFit.best, AiTask.chat: TaskFit.good};
    }
    if (lower.contains('r1') ||
        lower.contains('qwq') ||
        lower.contains('think') ||
        lower.contains('reason')) {
      return const {AiTask.reasoning: TaskFit.good, AiTask.chat: TaskFit.good};
    }
    return const {
      AiTask.chat: TaskFit.good,
      AiTask.writing: TaskFit.good,
      AiTask.summarizing: TaskFit.good,
      AiTask.translation: TaskFit.good,
    };
  }

  @override
  Stream<TextEvent> generateText(TextRequest request) {
    return cancellableStream<TextEvent>(
      mapError: _http.failureFromError,
      produce: (token, emit) async {
        final endpoint = await _endpoint();
        final options = <String, Object?>{
          if (request.temperature != null) 'temperature': request.temperature,
          if (request.maxOutputTokens != null)
            'num_predict': request.maxOutputTokens,
        };
        final body = <String, Object?>{
          'model': request.modelId,
          'stream': true,
          'messages': [
            if (request.systemPrompt != null)
              {'role': 'system', 'content': request.systemPrompt},
            for (final message in request.messages)
              {
                'role': message.role == ChatRole.user ? 'user' : 'assistant',
                'content': message.content,
              },
          ],
          if (options.isNotEmpty) 'options': options,
        };

        final http.StreamedResponse response;
        try {
          response = await _http.openStream(
            Uri.parse('$endpoint/api/chat'),
            body: body,
            abortTrigger: token.whenCancelled,
          );
        } on http.ClientException {
          if (token.isCancelled) rethrow;
          throw NetworkFailure(
            "Ollama isn't reachable at $endpoint. Is it running?",
          );
        }

        int? inputTokens;
        int? outputTokens;
        await for (final line in parseNdjson(response.stream)) {
          if (token.isCancelled) return;
          final error = jsonString(jsonPath(line, ['error']));
          if (error != null) throw ProviderFailure(error);
          final text = jsonString(jsonPath(line, ['message', 'content']));
          if (text != null && text.isNotEmpty) emit(TextDelta(text));
          if (jsonBool(jsonPath(line, ['done'])) ?? false) {
            inputTokens = jsonInt(jsonPath(line, ['prompt_eval_count']));
            outputTokens = jsonInt(jsonPath(line, ['eval_count']));
          }
        }
        emit(TextDone(inputTokens: inputTokens, outputTokens: outputTokens));
      },
    );
  }
}
