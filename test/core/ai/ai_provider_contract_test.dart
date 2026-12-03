import 'dart:convert';

import 'package:aihubi/core/ai/data/http/stream_parsers.dart';
import 'package:aihubi/core/ai/data/providers/anthropic/anthropic_provider.dart';
import 'package:aihubi/core/ai/data/providers/gemini/gemini_catalog.dart';
import 'package:aihubi/core/ai/data/providers/gemini/gemini_provider.dart';
import 'package:aihubi/core/ai/data/providers/huggingface/huggingface_provider.dart';
import 'package:aihubi/core/ai/data/providers/mock/mock_providers.dart';
import 'package:aihubi/core/ai/data/providers/runway/runway_provider.dart';
import 'package:aihubi/core/ai/data/providers/zero_shot/llm_classification_provider.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/ai_provider_registry.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:aihubi/core/ai/presentation/catalog_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/fakes.dart';

http.Response _bytes(String body, {int status = 200}) =>
    http.Response.bytes(utf8.encode(body), status);

String _sse(List<(String, Object)> events) => [
  for (final (name, data) in events) 'event: $name\ndata: ${jsonEncode(data)}\n\n',
].join();

const _hello = [ChatMessage(role: ChatRole.user, content: 'hello')];

void main() {
  group('TextProvider contract', () {
    test('streams deltas, then exactly one TextDone, then closes', () async {
      final provider = MockTextProvider(wordDelay: Duration.zero);
      final events = await provider
          .generateText(
            TextRequest(modelId: MockTextProvider.model.id, messages: _hello),
          )
          .toList();

      expect(events, isNotEmpty);
      expect(events.last, isA<TextDone>());
      expect(events.whereType<TextDone>(), hasLength(1));
      expect(
        events.sublist(0, events.length - 1),
        everyElement(isA<TextDelta>()),
      );
      final text = events.whereType<TextDelta>().map((e) => e.text).join();
      expect(text, contains('hello'));
    });

    test('Gemini sends stateless history and parses step deltas', () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        return _bytes(
          _sse([
            (
              'interaction.created',
              {
                'event_type': 'interaction.created',
                'interaction': {'id': 'v1_1', 'status': 'in_progress'},
              },
            ),
            (
              'step.delta',
              {
                'event_type': 'step.delta',
                'index': 0,
                'delta': {'type': 'thought_summary', 'text': 'thinking'},
              },
            ),
            (
              'step.delta',
              {
                'event_type': 'step.delta',
                'index': 1,
                'delta': {'type': 'text', 'text': 'Hel'},
              },
            ),
            (
              'step.delta',
              {
                'event_type': 'step.delta',
                'index': 1,
                'delta': {'type': 'text', 'text': 'lo'},
              },
            ),
            (
              'interaction.completed',
              {
                'event_type': 'interaction.completed',
                'interaction': {
                  'id': 'v1_1',
                  'status': 'completed',
                  'usage': {'total_input_tokens': 5, 'total_output_tokens': 2},
                },
              },
            ),
          ]),
        );
      });
      final provider = GeminiProvider(
        client: client,
        credentials: MemoryCredentialStore({'gemini': 'test-key'}),
        media: MemoryMediaStore(),
      );

      final events = await provider
          .generateText(
            const TextRequest(
              modelId: 'gemini-3.8-flash',
              systemPrompt: 'Be brief.',
              messages: [
                ChatMessage(role: ChatRole.user, content: 'Hi'),
                ChatMessage(role: ChatRole.assistant, content: 'Hey'),
                ChatMessage(role: ChatRole.user, content: 'Again'),
              ],
            ),
          )
          .toList();

      final text = events.whereType<TextDelta>().map((e) => e.text).join();
      expect(text, 'Hello');
      final done = events.last as TextDone;
      expect(done.inputTokens, 5);
      expect(done.outputTokens, 2);

      final request = requests.single;
      expect(
        request.url.toString(),
        'https://generativelanguage.googleapis.com/v1beta/interactions?alt=sse',
      );
      expect(request.headers['x-goog-api-key'], 'test-key');
      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect(body['store'], false);
      expect(body['stream'], true);
      expect(body['system_instruction'], 'Be brief.');
      final input = body['input'] as List<Object?>;
      expect(input, hasLength(3));
      expect((input[1] as Map<String, Object?>)['type'], 'model_output');
    });

    test('Anthropic parses Messages events and token usage', () async {
      late http.Request sent;
      final client = MockClient((request) async {
        sent = request;
        return _bytes(
          _sse([
            (
              'message_start',
              {
                'type': 'message_start',
                'message': {
                  'usage': {'input_tokens': 10},
                },
              },
            ),
            (
              'content_block_delta',
              {
                'type': 'content_block_delta',
                'index': 0,
                'delta': {'type': 'text_delta', 'text': 'Hi '},
              },
            ),
            ('ping', {'type': 'ping'}),
            (
              'content_block_delta',
              {
                'type': 'content_block_delta',
                'index': 0,
                'delta': {'type': 'text_delta', 'text': 'there'},
              },
            ),
            (
              'message_delta',
              {
                'type': 'message_delta',
                'delta': {'stop_reason': 'end_turn'},
                'usage': {'output_tokens': 3},
              },
            ),
            ('message_stop', {'type': 'message_stop'}),
          ]),
        );
      });
      final provider = AnthropicProvider(
        client: client,
        credentials: MemoryCredentialStore({'anthropic': 'test-key'}),
      );

      final events = await provider
          .generateText(
            const TextRequest(modelId: 'claude-haiku-5-5', messages: _hello),
          )
          .toList();

      expect(events.whereType<TextDelta>().map((e) => e.text).join(), 'Hi there');
      final done = events.last as TextDone;
      expect(done.inputTokens, 10);
      expect(done.outputTokens, 3);
      expect(sent.headers['x-api-key'], 'test-key');
      expect(sent.headers['anthropic-version'], '2023-06-01');
      final body = jsonDecode(sent.body) as Map<String, Object?>;
      expect(body['max_tokens'], isA<int>());
    });

    test('a missing key fails with MissingCredential', () async {
      final provider = AnthropicProvider(
        client: MockClient((_) async => _bytes('')),
        credentials: MemoryCredentialStore(),
      );
      await expectLater(
        provider
            .generateText(
              const TextRequest(modelId: 'claude-haiku-5-5', messages: _hello),
            )
            .toList(),
        throwsA(isA<MissingCredential>()),
      );
    });

    test('HTTP 401 maps to InvalidCredential', () async {
      final provider = AnthropicProvider(
        client: MockClient(
          (_) async => _bytes(
            jsonEncode({
              'type': 'error',
              'error': {'type': 'authentication_error', 'message': 'bad key'},
            }),
            status: 401,
          ),
        ),
        credentials: MemoryCredentialStore({'anthropic': 'wrong'}),
      );
      await expectLater(
        provider
            .generateText(
              const TextRequest(modelId: 'claude-haiku-5-5', messages: _hello),
            )
            .toList(),
        throwsA(
          isA<InvalidCredential>().having(
            (f) => f.message,
            'message',
            contains('bad key'),
          ),
        ),
      );
    });
  });

  group('Registry and ranking', () {
    test('derives capabilities from the implemented interfaces', () {
      final registry = mockRegistry();
      expect(registry.textProviders, hasLength(1));
      expect(registry.videoProviders, hasLength(1));
      expect(registry.classificationProviders, hasLength(1));
      expect(
        registry.providersFor(AiCapability.video).single.id,
        MockVideoProvider.providerId,
      );
    });

    test('rejects duplicate provider ids', () {
      expect(
        () => AiProviderRegistry([MockTextProvider(), MockTextProvider()]),
        throwsArgumentError,
      );
    });

    test('lists one credential per owner, even with adapters', () {
      final gemini = GeminiProvider(
        client: MockClient((_) async => _bytes('')),
        credentials: MemoryCredentialStore(),
        media: MemoryMediaStore(),
      );
      final registry = AiProviderRegistry([
        gemini,
        LlmClassificationProvider(inner: gemini),
      ]);
      expect(registry.credentials, hasLength(1));
      expect(registry.credentials.single.ownerId, GeminiProvider.providerId);
      expect(registry.classificationProviders, hasLength(1));
    });

    test('ranks best fits first and mocks last', () {
      final gemini = GeminiProvider(
        client: MockClient((_) async => _bytes('')),
        credentials: MemoryCredentialStore(),
        media: MemoryMediaStore(),
      );
      final mock = MockTextProvider();
      final catalog = CapabilityCatalog(
        entries: [
          ModelEntry(model: MockTextProvider.model, provider: mock),
          for (final model in GeminiCatalog.text)
            ModelEntry(model: model, provider: gemini),
        ],
        unavailable: const {},
      );

      final ranked = catalog.rankedFor(AiTask.coding);
      expect(ranked.map((r) => r.key), [
        'gemini/gemini-3.8-flash',
        'gemini/gemini-4-argon',
        'mock-text/mock-echo',
      ]);
      expect(ranked.first.fit, TaskFit.best);
      expect(resolveSelection(ranked, 'missing')?.key, ranked.first.key);
      expect(resolveSelection(ranked, ranked.last.key)?.key, ranked.last.key);
    });
  });

  group('Parsers', () {
    test('SSE joins multi-line data and skips comments', () async {
      final bytes = Stream.value(
        utf8.encode(': keep-alive\nevent: a\ndata: one\ndata: two\n\ndata: x\n\n'),
      );
      final events = await parseSse(bytes).toList();
      expect(events, hasLength(2));
      expect(events[0].event, 'a');
      expect(events[0].data, 'one\ntwo');
      expect(events[1].event, isNull);
      expect(events[1].data, 'x');
    });

    test('LLM label JSON tolerates fences, dedupes and clamps', () {
      final labels = parseLabelJson(
        'Sure:\n```json\n{"labels": [{"label": "joy", "confidence": 1.4}, '
        '{"label": "fear", "confidence": 0.2}, '
        '{"label": "Joy", "confidence": 0.1}]}\n```',
      );
      expect(labels.map((l) => l.label), ['joy', 'fear']);
      expect(labels.first.confidence, 1.0);
    });

    test('Hugging Face shapes: flat, nested and zero-shot', () {
      expect(
        parseHuggingFaceLabels([
          {'label': 'POSITIVE', 'score': 0.9},
        ]).single.label,
        'POSITIVE',
      );
      expect(
        parseHuggingFaceLabels([
          [
            {'label': 'a', 'score': 0.1},
            {'label': 'b', 'score': 0.8},
          ],
        ]),
        hasLength(2),
      );
      final zeroShot = parseHuggingFaceLabels({
        'labels': ['billing', 'bug'],
        'scores': [0.7, 0.3],
      });
      expect(zeroShot.first.label, 'billing');
      expect(zeroShot.last.confidence, 0.3);
    });
  });

  group('Classification', () {
    test('zero-shot adapter returns sorted labels from model JSON', () async {
      final adapter = LlmClassificationProvider(inner: _JsonTextProvider());
      final labels = await adapter.classify(
        const ClassificationRequest(
          modelId: 'json-model',
          task: AiTask.sentiment,
          input: ClassificationTextInput('Great product'),
        ),
      );
      expect(labels.map((l) => l.label), ['positive', 'neutral']);
    });

    test('zero-shot adapter refuses images', () async {
      final adapter = LlmClassificationProvider(inner: _JsonTextProvider());
      await expectLater(
        adapter.classify(
          ClassificationRequest(
            modelId: 'json-model',
            task: AiTask.imageLabeling,
            input: ClassificationImageInput(
              bytes: utf8.encode('not an image'),
              mimeType: 'image/png',
            ),
          ),
        ),
        throwsA(isA<UnsupportedRequest>()),
      );
    });
  });

  group('VideoProvider contract', () {
    test('mock walks queued, running, then a placeholder', () async {
      final provider = MockVideoProvider(stepDelay: Duration.zero);
      final job = await provider.submitVideo(
        const VideoRequest(modelId: 'mock-reel', prompt: 'waves'),
      );
      final statuses = await provider.watchVideo(job).toList();
      expect(statuses.first, isA<VideoQueued>());
      expect(statuses.whereType<VideoRunning>(), isNotEmpty);
      expect(statuses.last, isA<VideoSucceeded>());
      expect(statuses.where((s) => s.isTerminal), hasLength(1));
    });

    test('Runway polls until SUCCEEDED and saves the clip', () async {
      var polls = 0;
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final path = request.url.path;
        if (path == '/v1/text_to_video') {
          return _bytes(jsonEncode({'id': 'task-1'}));
        }
        if (path == '/v1/tasks/task-1') {
          polls++;
          return _bytes(
            jsonEncode(
              polls == 1
                  ? {'status': 'RUNNING', 'progress': 0.5}
                  : {
                      'status': 'SUCCEEDED',
                      'output': ['https://cdn.example.com/out.mp4'],
                    },
            ),
          );
        }
        if (request.url.host == 'cdn.example.com') {
          return http.Response.bytes([1, 2, 3], 200);
        }
        return _bytes('{}', status: 404);
      });
      final media = MemoryMediaStore();
      final provider = RunwayProvider(
        client: client,
        credentials: MemoryCredentialStore({'runway': 'test-key'}),
        media: media,
        pollInterval: Duration.zero,
      );

      final job = await provider.submitVideo(
        const VideoRequest(
          modelId: 'gen4.5',
          prompt: 'A lighthouse at dusk',
          durationSeconds: 5,
        ),
      );
      final statuses = await provider.watchVideo(job).toList();

      expect(statuses.first, isA<VideoRunning>());
      final done = statuses.last as VideoSucceeded;
      expect((done.output as VideoFile).path, '/memory/runway_task-1.mp4');
      expect(media.saved['runway_task-1'], [1, 2, 3]);

      final submit = jsonDecode(requests.first.body) as Map<String, Object?>;
      expect(submit['ratio'], '1280:720');
      expect(submit['duration'], 5);
      expect(requests.first.headers['x-runway-version'], '2024-11-06');
      final download = requests.last;
      expect(download.url.host, 'cdn.example.com');
      expect(download.headers.containsKey('authorization'), isFalse);
    });
  });
}

/// A text provider that always answers with fixed classification JSON.
final class _JsonTextProvider implements TextProvider {
  @override
  String get id => 'json';

  @override
  String get displayName => 'JSON';

  @override
  ProviderBrand get brand => const ProviderBrand(
    monogram: 'J',
    shape: BrandShape.circle,
    tone: BrandTone.ink,
  );

  @override
  ProviderCredential get credential => const NoCredential();

  @override
  bool get isMock => true;

  @override
  Future<List<AiModel>> listTextModels() async => const [];

  @override
  Stream<TextEvent> generateText(TextRequest request) async* {
    yield const TextDelta('{"labels": [{"label": "neutral", "confidence": 0.2}, ');
    yield const TextDelta('{"label": "positive", "confidence": 0.8}]}');
    yield const TextDone();
  }
}
