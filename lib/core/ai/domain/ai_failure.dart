/// Every error a provider can surface. Providers map their own HTTP and
/// parsing errors into one of these; raw exceptions never reach the UI.
sealed class AiFailure implements Exception {
  const AiFailure(this.message);

  /// A short, user-readable explanation.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No key or endpoint is saved for [credentialOwnerId].
final class MissingCredential extends AiFailure {
  const MissingCredential(this.credentialOwnerId, super.message);

  final String credentialOwnerId;
}

/// The provider rejected the saved key.
final class InvalidCredential extends AiFailure {
  const InvalidCredential(this.credentialOwnerId, super.message);

  final String credentialOwnerId;
}

/// Too many requests, or the account ran out of quota.
final class RateLimited extends AiFailure {
  const RateLimited(super.message, {this.retryAfter});

  final Duration? retryAfter;
}

/// The provider could not be reached.
final class NetworkFailure extends AiFailure {
  const NetworkFailure(super.message);
}

/// The provider refused the content for safety reasons.
final class ContentBlocked extends AiFailure {
  const ContentBlocked(super.message);
}

/// The request is not valid for the chosen model.
final class UnsupportedRequest extends AiFailure {
  const UnsupportedRequest(super.message);
}

/// Any other provider-side error.
final class ProviderFailure extends AiFailure {
  const ProviderFailure(super.message, {this.statusCode});

  final int? statusCode;
}
