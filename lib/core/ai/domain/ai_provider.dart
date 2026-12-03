/// Base contract for every AI backend: Gemini, OpenAI, Anthropic, Ollama,
/// Runway, Hugging Face and the mocks. Capabilities come from the
/// sub-interfaces a provider implements ([TextProvider], [VideoProvider],
/// [ClassificationProvider]).
abstract interface class AiProvider {
  /// Stable machine id, e.g. `gemini`.
  String get id;

  String get displayName;

  /// How the provider is drawn in the UI.
  ProviderBrand get brand;

  /// What the user must configure before the provider works.
  ProviderCredential get credential;

  /// True for placeholder providers, so the UI can label them honestly.
  bool get isMock;
}

/// Implemented by providers that can verify their configuration, such as a
/// self-hosted server address.
abstract interface class ConnectionTester {
  /// Returns a short success message, or throws an [AiFailure].
  Future<String> testConnection();
}

/// Geometric base shape for a provider's monogram.
enum BrandShape { circle, square, diamond, hexagon, triangle, ring }

/// Which palette color fills the monogram shape.
enum BrandTone { brand, accent, ink }

/// Visual identity of a provider, described without any UI types so the
/// domain stays framework-free.
final class ProviderBrand {
  const ProviderBrand({
    required this.monogram,
    required this.shape,
    required this.tone,
    this.logoAsset,
  });

  /// One or two characters drawn inside the shape.
  final String monogram;
  final BrandShape shape;
  final BrandTone tone;

  /// Optional path to an official logo bundled under `assets/`. When set,
  /// it replaces the monogram.
  final String? logoAsset;
}

/// What a provider needs before it can be called.
sealed class ProviderCredential {
  const ProviderCredential();

  /// The provider id whose stored credential this is. Adapters that reuse
  /// another provider's key point at that provider.
  String? get ownerId;
}

final class NoCredential extends ProviderCredential {
  const NoCredential();

  @override
  String? get ownerId => null;
}

/// A secret key the user pastes in.
final class ApiKeyCredential extends ProviderCredential {
  const ApiKeyCredential({
    required this.owner,
    required this.ownerName,
    required this.consoleUrl,
    this.keyPrefixHint,
  });

  final String owner;
  final String ownerName;

  /// Where the user creates a key.
  final String consoleUrl;

  /// Typical key prefix, shown as a hint (e.g. `sk-`).
  final String? keyPrefixHint;

  @override
  String get ownerId => owner;
}

/// A base URL for a self-hosted server.
final class EndpointCredential extends ProviderCredential {
  const EndpointCredential({
    required this.owner,
    required this.ownerName,
    required this.defaultEndpoint,
  });

  final String owner;
  final String ownerName;
  final String defaultEndpoint;

  @override
  String get ownerId => owner;
}
