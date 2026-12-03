import 'package:aihubi/core/ai/data/providers/anthropic/anthropic_catalog.dart';
import 'package:aihubi/core/ai/data/providers/anthropic/anthropic_provider.dart';
import 'package:aihubi/core/ai/data/providers/gemini/gemini_catalog.dart';
import 'package:aihubi/core/ai/data/providers/gemini/gemini_provider.dart';
import 'package:aihubi/core/ai/data/providers/huggingface/huggingface_provider.dart';
import 'package:aihubi/core/ai/data/providers/mock/mock_providers.dart';
import 'package:aihubi/core/ai/data/providers/ollama/ollama_provider.dart';
import 'package:aihubi/core/ai/data/providers/openai/openai_catalog.dart';
import 'package:aihubi/core/ai/data/providers/openai/openai_provider.dart';
import 'package:aihubi/core/ai/data/providers/runway/runway_provider.dart';
import 'package:aihubi/core/ai/data/providers/zero_shot/llm_classification_provider.dart';
import 'package:aihubi/core/ai/domain/ai_provider_registry.dart';
import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:aihubi/core/credentials/secure_credential_store.dart';
import 'package:aihubi/core/storage/media_store.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

/// Shared HTTP client for every provider.
final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final credentialStoreProvider = Provider<CredentialStore>(
  (ref) => SecureCredentialStore(),
);

final mediaStoreProvider = Provider<MediaStore>((ref) => const AppMediaStore());

/// Mock providers are offered in debug and profile builds only.
final showMockProvidersProvider = Provider<bool>((ref) => !kReleaseMode);

/// Every provider the app can use.
///
/// This is the only place providers are registered. Adding a provider means
/// adding one entry here; screens pick it up from the registry.
final aiRegistryProvider = Provider<AiProviderRegistry>((ref) {
  final client = ref.watch(httpClientProvider);
  final credentials = ref.watch(credentialStoreProvider);
  final media = ref.watch(mediaStoreProvider);

  final gemini = GeminiProvider(
    client: client,
    credentials: credentials,
    media: media,
  );
  final openAi = OpenAiProvider(client: client, credentials: credentials);
  final anthropic = AnthropicProvider(client: client, credentials: credentials);
  final ollama = OllamaProvider(client: client, credentials: credentials);

  return AiProviderRegistry([
    gemini,
    openAi,
    anthropic,
    ollama,
    RunwayProvider(client: client, credentials: credentials, media: media),
    HuggingFaceProvider(client: client, credentials: credentials),
    LlmClassificationProvider(
      inner: anthropic,
      modelIds: AnthropicCatalog.zeroShotModelIds,
    ),
    LlmClassificationProvider(
      inner: gemini,
      modelIds: GeminiCatalog.zeroShotModelIds,
    ),
    LlmClassificationProvider(
      inner: openAi,
      modelIds: OpenAiCatalog.zeroShotModelIds,
    ),
    LlmClassificationProvider(inner: ollama),
    if (ref.watch(showMockProvidersProvider)) ...[
      MockTextProvider(),
      MockVideoProvider(),
      MockClassificationProvider(),
    ],
  ]);
});
