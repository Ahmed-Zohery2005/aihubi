import 'package:aihubi/core/ai/ai_providers.dart';
import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A model together with the provider that serves it.
final class ModelEntry {
  const ModelEntry({required this.model, required this.provider});

  final AiModel model;
  final AiProvider provider;

  String get key => model.key;
}

/// A model ranked for one task.
final class RankedModel {
  const RankedModel({required this.entry, required this.fit});

  final ModelEntry entry;
  final TaskFit fit;

  AiModel get model => entry.model;
  AiProvider get provider => entry.provider;
  String get key => entry.key;
}

/// All models for a capability, plus providers that could not list theirs
/// (for example, Ollama not running).
final class CapabilityCatalog {
  const CapabilityCatalog({required this.entries, required this.unavailable});

  final List<ModelEntry> entries;

  /// Provider display name -> why its models are missing.
  final Map<String, AiFailure> unavailable;

  /// Models that suit [task], best first. Within the same fit, real
  /// providers come before mocks and catalog order is kept.
  List<RankedModel> rankedFor(AiTask task) {
    final indexed = <(int, RankedModel)>[
      for (var i = 0; i < entries.length; i++)
        if (entries[i].model.fitFor(task) case final fit?)
          (i, RankedModel(entry: entries[i], fit: fit)),
    ];
    indexed.sort((a, b) {
      final byFit = a.$2.fit.rank.compareTo(b.$2.fit.rank);
      if (byFit != 0) return byFit;
      final byMock = (a.$2.provider.isMock ? 1 : 0).compareTo(
        b.$2.provider.isMock ? 1 : 0,
      );
      if (byMock != 0) return byMock;
      return a.$1.compareTo(b.$1);
    });
    return [for (final item in indexed) item.$2];
  }

  /// Distinct providers that offer at least one model, in catalog order.
  List<AiProvider> get providers {
    final seen = <String>{};
    return [
      for (final entry in entries)
        if (seen.add(entry.provider.id)) entry.provider,
    ];
  }
}

/// The current selection inside [ranked]: the model with [key] if it is
/// still offered, otherwise the top-ranked model.
RankedModel? resolveSelection(List<RankedModel> ranked, String? key) {
  if (ranked.isEmpty) return null;
  for (final item in ranked) {
    if (item.key == key) return item;
  }
  return ranked.first;
}

typedef _ProviderModels = (AiProvider, List<AiModel>, AiFailure?);

Future<_ProviderModels> _loadModels(
  AiProvider provider,
  AiCapability capability,
) async {
  try {
    final models = switch ((capability, provider)) {
      (AiCapability.text, final TextProvider p) => await p.listTextModels(),
      (AiCapability.video, final VideoProvider p) => await p.listVideoModels(),
      (AiCapability.classification, final ClassificationProvider p) =>
        await p.listClassificationModels(),
      _ => const <AiModel>[],
    };
    return (provider, models, null);
  } catch (error) {
    final failure = error is AiFailure
        ? error
        : ProviderFailure(
            'Could not load models from ${provider.displayName}.',
          );
    return (provider, const <AiModel>[], failure);
  }
}

final capabilityCatalogProvider =
    FutureProvider.family<CapabilityCatalog, AiCapability>((
      ref,
      capability,
    ) async {
      final registry = ref.watch(aiRegistryProvider);
      final results = await Future.wait([
        for (final provider in registry.providersFor(capability))
          _loadModels(provider, capability),
      ]);

      final entries = <ModelEntry>[];
      final unavailable = <String, AiFailure>{};
      for (final (provider, models, failure) in results) {
        if (failure != null) unavailable[provider.displayName] = failure;
        for (final model in models) {
          entries.add(ModelEntry(model: model, provider: provider));
        }
      }
      return CapabilityCatalog(entries: entries, unavailable: unavailable);
    });

enum CredentialState { ready, missing, notNeeded }

/// Whether the credential owned by [ownerId] is configured. Invalidate after
/// saving or deleting a key.
final credentialStateProvider = FutureProvider.family<CredentialState, String>(
  (ref, ownerId) async {
    final registry = ref.watch(aiRegistryProvider);
    final store = ref.watch(credentialStoreProvider);
    final credential = registry.credentials
        .where((c) => c.ownerId == ownerId)
        .firstOrNull;
    return switch (credential) {
      ApiKeyCredential() =>
        ((await store.readApiKey(ownerId))?.isNotEmpty ?? false)
            ? CredentialState.ready
            : CredentialState.missing,
      EndpointCredential() => CredentialState.ready,
      NoCredential() || null => CredentialState.notNeeded,
    };
  },
);

/// Credential state for a provider, without a lookup when none is needed.
CredentialState? credentialStateOf(WidgetRef ref, AiProvider provider) {
  final owner = provider.credential.ownerId;
  if (owner == null) return CredentialState.notNeeded;
  return ref.watch(credentialStateProvider(owner)).value;
}
