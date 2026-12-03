import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/catalog_sources.dart';
import 'package:aihubi/core/net/json.dart';

/// Reads the catalog JSON format (see `assets/data/catalog.json`).
abstract final class CatalogCodec {
  /// The newest schema this build understands.
  static const supportedSchema = 1;

  static Catalog decode(String source, {required CatalogOrigin origin}) {
    final json = tryDecodeJson(source);
    final schema = jsonInt(jsonPath(json, ['schemaVersion']));
    if (schema == null) {
      throw const CatalogException('The catalog is not valid JSON.');
    }
    if (schema > supportedSchema) {
      throw CatalogException(
        'The catalog needs a newer version of the app (schema $schema).',
      );
    }
    final updatedOn = _date(jsonPath(json, ['updatedOn']));
    if (updatedOn == null) {
      throw const CatalogException('The catalog has no update date.');
    }

    final boards = <Leaderboard>[];
    for (final raw in jsonList(jsonPath(json, ['leaderboards'])) ?? const []) {
      final board = _board(raw, fallbackDate: updatedOn);
      if (board != null) boards.add(board);
    }
    if (boards.isEmpty) {
      throw const CatalogException('The catalog has no leaderboards.');
    }
    return Catalog(
      schemaVersion: schema,
      updatedOn: updatedOn,
      leaderboards: boards,
      origin: origin,
    );
  }

  /// Unknown tasks or metrics are skipped, so older apps keep working
  /// when new leaderboards are added to the file.
  static Leaderboard? _board(Object? raw, {required DateTime fallbackDate}) {
    final task = RankingTask.byName(jsonString(jsonPath(raw, ['task'])) ?? '');
    final metric = switch (jsonString(jsonPath(raw, ['metric']))) {
      'elo' => Metric.elo,
      'index' => Metric.benchmark,
      'wer' => Metric.wer,
      _ => null,
    };
    final source = jsonString(jsonPath(raw, ['source']));
    final sourceUrl = jsonString(jsonPath(raw, ['sourceUrl']));
    if (task == null || metric == null || source == null || sourceUrl == null) {
      return null;
    }
    final entries = <LeaderboardEntry>[
      for (final item in jsonList(jsonPath(raw, ['entries'])) ?? const [])
        ?_entry(item),
    ];
    return Leaderboard(
      task: task,
      source: source,
      sourceUrl: sourceUrl,
      metric: metric,
      verifiedOn: _date(jsonPath(raw, ['verifiedOn'])) ?? fallbackDate,
      priceUnit: jsonString(jsonPath(raw, ['priceUnit'])),
      entries: entries,
    );
  }

  static LeaderboardEntry? _entry(Object? raw) {
    final name = jsonString(jsonPath(raw, ['name']));
    final score = jsonDouble(jsonPath(raw, ['score']));
    if (name == null || score == null) return null;
    return LeaderboardEntry(
      name: name,
      creator: jsonString(jsonPath(raw, ['creator'])),
      score: score,
      released: jsonString(jsonPath(raw, ['released'])),
      price: jsonDouble(jsonPath(raw, ['price'])),
      openWeights: jsonBool(jsonPath(raw, ['openWeights'])),
      hasApi: jsonBool(jsonPath(raw, ['api'])) ?? true,
      note: jsonString(jsonPath(raw, ['note'])),
    );
  }

  static DateTime? _date(Object? value) {
    final text = jsonString(value);
    return text == null ? null : DateTime.tryParse(text);
  }
}
