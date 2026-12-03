import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/catalog_sources.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// Returns a fixed catalog (or nothing).
class FakeCatalogSource implements CatalogSource {
  FakeCatalogSource([this.catalog]);

  final Catalog? catalog;

  @override
  Future<Catalog?> load() async => catalog;
}

class MemoryCatalogCache implements CatalogCache {
  String? stored;

  @override
  Future<String?> read() async => stored;

  @override
  Future<void> write(String json) async {
    stored = json;
  }
}

class FakeTrendingSource implements TrendingSource {
  FakeTrendingSource(this.models);

  final List<TrendingModel> models;

  @override
  Future<List<TrendingModel>> trending(RankingTask task, {int limit = 20}) async =>
      models;
}

LeaderboardEntry entry(
  String name,
  double score, {
  String? creator = 'Acme',
  double? price,
  bool? openWeights,
  bool hasApi = true,
  String? released,
}) => LeaderboardEntry(
  name: name,
  creator: creator,
  score: score,
  price: price,
  openWeights: openWeights,
  hasApi: hasApi,
  released: released,
);

Leaderboard board(
  RankingTask task,
  List<LeaderboardEntry> entries, {
  Metric metric = Metric.elo,
}) => Leaderboard(
  task: task,
  source: 'Test Arena',
  sourceUrl: 'https://example.com/board',
  metric: metric,
  verifiedOn: DateTime(2026, 11, 27),
  priceUnit: 'USD per minute',
  entries: entries,
);

/// One small leaderboard per task.
Catalog sampleCatalog({DateTime? updatedOn}) => Catalog(
  schemaVersion: 1,
  updatedOn: updatedOn ?? DateTime(2026, 11, 27),
  origin: CatalogOrigin.bundled,
  leaderboards: [
    board(RankingTask.textToVideo, [
      entry('Clip Pro', 1175, creator: 'Alpha', price: 12, released: '2026-08'),
      entry('Open Reel', 1164, creator: 'Beta', openWeights: true, price: 4.8),
      entry('Studio X', 1150, creator: 'Gamma', hasApi: false),
    ]),
    board(RankingTask.imageToVideo, [entry('Motion One', 1163)]),
    board(RankingTask.textToImage, [entry('Painter', 1264)]),
    board(RankingTask.llmIntelligence, [
      entry('Thinker', 65),
    ], metric: Metric.benchmark),
    board(RankingTask.openWeightLlm, [
      entry('Open Thinker', 47, openWeights: true),
    ], metric: Metric.benchmark),
    board(RankingTask.textToSpeech, [entry('Voice', 1343)]),
    board(RankingTask.speechToText, [entry('Ears', 1.95)], metric: Metric.wer),
  ],
);

/// Overrides that keep tests offline and deterministic.
List<Override> offlineOverrides({
  Catalog? catalog,
  Catalog? cached,
  List<TrendingModel>? trending,
}) => [
  bundledCatalogSourceProvider.overrideWithValue(
    FakeCatalogSource(catalog ?? sampleCatalog()),
  ),
  cachedCatalogSourceProvider.overrideWithValue(FakeCatalogSource(cached)),
  remoteCatalogSourceProvider.overrideWithValue(FakeCatalogSource()),
  trendingSourceProvider.overrideWithValue(FakeTrendingSource(trending ?? const [])),
  clockProvider.overrideWithValue(() => DateTime(2026, 11, 28)),
];
