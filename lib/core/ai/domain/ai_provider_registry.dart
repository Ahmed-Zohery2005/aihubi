import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_provider.dart';
import 'package:aihubi/core/ai/domain/classification/classification_provider.dart';
import 'package:aihubi/core/ai/domain/text/text_provider.dart';
import 'package:aihubi/core/ai/domain/video/video_provider.dart';

/// The set of providers the app knows about. A capability is derived from the
/// interfaces a provider implements, so there is no flag to keep in sync.
final class AiProviderRegistry {
  AiProviderRegistry(List<AiProvider> providers)
    : _providers = List.unmodifiable(providers) {
    final ids = <String>{};
    for (final provider in _providers) {
      if (!ids.add(provider.id)) {
        throw ArgumentError('Duplicate provider id: ${provider.id}');
      }
    }
  }

  final List<AiProvider> _providers;

  List<AiProvider> get all => _providers;

  List<TextProvider> get textProviders =>
      _providers.whereType<TextProvider>().toList();

  List<VideoProvider> get videoProviders =>
      _providers.whereType<VideoProvider>().toList();

  List<ClassificationProvider> get classificationProviders =>
      _providers.whereType<ClassificationProvider>().toList();

  List<AiProvider> providersFor(AiCapability capability) =>
      switch (capability) {
        AiCapability.text => textProviders,
        AiCapability.video => videoProviders,
        AiCapability.classification => classificationProviders,
      };

  AiProvider? byId(String id) {
    for (final provider in _providers) {
      if (provider.id == id) return provider;
    }
    return null;
  }

  /// One entry per stored credential, in registration order. Adapters that
  /// borrow another provider's key do not add a second entry.
  List<ProviderCredential> get credentials {
    final seen = <String>{};
    final result = <ProviderCredential>[];
    for (final provider in _providers) {
      final credential = provider.credential;
      final owner = credential.ownerId;
      if (owner != null && seen.add(owner)) result.add(credential);
    }
    return result;
  }

  /// The provider that owns the credential [ownerId].
  AiProvider? credentialOwner(String ownerId) => byId(ownerId);
}
