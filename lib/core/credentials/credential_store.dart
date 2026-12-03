/// Persists API keys and self-hosted endpoints per provider.
///
/// Implementations must keep secrets out of logs and plain-text files.
abstract interface class CredentialStore {
  Future<String?> readApiKey(String ownerId);
  Future<void> writeApiKey(String ownerId, String apiKey);
  Future<void> deleteApiKey(String ownerId);

  Future<String?> readEndpoint(String ownerId);
  Future<void> writeEndpoint(String ownerId, String endpoint);
  Future<void> deleteEndpoint(String ownerId);
}
