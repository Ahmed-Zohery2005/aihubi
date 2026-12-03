import 'package:aihubi/core/catalog/domain/catalog_models.dart';

/// Thrown by sources when data cannot be loaded or read.
final class CatalogException implements Exception {
  const CatalogException(this.message);

  final String message;

  @override
  String toString() => 'CatalogException: $message';
}

/// Supplies leaderboard data. New sources (another leaderboard, a private
/// server) are new implementations; screens never change.
abstract interface class CatalogSource {
  /// Returns the catalog, or null when this source has nothing to offer
  /// (for example, no remote address configured). Throws [CatalogException]
  /// when data exists but cannot be read.
  Future<Catalog?> load();
}

/// Keeps the last good remote catalog on the device.
abstract interface class CatalogCache {
  Future<String?> read();
  Future<void> write(String json);
}

/// Live list of open models that are trending for a task.
abstract interface class TrendingSource {
  Future<List<TrendingModel>> trending(RankingTask task, {int limit});
}
