import 'package:aihubi/core/credentials/credential_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// [CredentialStore] backed by the platform keystore: Keychain on iOS,
/// the Android keystore, and libsecret on Linux.
class SecureCredentialStore implements CredentialStore {
  SecureCredentialStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  static String _keyFor(String ownerId) => 'aihubi.apiKey.$ownerId';
  static String _endpointFor(String ownerId) => 'aihubi.endpoint.$ownerId';

  @override
  Future<String?> readApiKey(String ownerId) =>
      _storage.read(key: _keyFor(ownerId));

  @override
  Future<void> writeApiKey(String ownerId, String apiKey) =>
      _storage.write(key: _keyFor(ownerId), value: apiKey.trim());

  @override
  Future<void> deleteApiKey(String ownerId) =>
      _storage.delete(key: _keyFor(ownerId));

  @override
  Future<String?> readEndpoint(String ownerId) =>
      _storage.read(key: _endpointFor(ownerId));

  @override
  Future<void> writeEndpoint(String ownerId, String endpoint) =>
      _storage.write(key: _endpointFor(ownerId), value: endpoint.trim());

  @override
  Future<void> deleteEndpoint(String ownerId) =>
      _storage.delete(key: _endpointFor(ownerId));
}
