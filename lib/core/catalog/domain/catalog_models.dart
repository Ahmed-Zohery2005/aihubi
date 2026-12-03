/// What kind of output a model produces.
enum Modality { video, image, text, audio }

/// How a leaderboard scores models.
enum Metric {
  /// Arena Elo from blind human votes. Higher is better.
  elo(higherIsBetter: true, label: 'Elo'),

  /// A composite benchmark index. Higher is better.
  benchmark(higherIsBetter: true, label: 'Index'),

  /// Word error rate in percent. Lower is better.
  wer(higherIsBetter: false, label: 'WER %');

  const Metric({required this.higherIsBetter, required this.label});

  final bool higherIsBetter;
  final String label;
}

/// A job a developer wants a model for. Each task has its own leaderboard.
enum RankingTask {
  textToVideo(Modality.video, 'text-to-video'),
  imageToVideo(Modality.video, 'image-to-video'),
  textToImage(Modality.image, 'text-to-image'),
  llmIntelligence(Modality.text, 'text-generation'),
  openWeightLlm(Modality.text, 'text-generation'),
  textToSpeech(Modality.audio, 'text-to-speech'),
  speechToText(Modality.audio, 'automatic-speech-recognition');

  const RankingTask(this.modality, this.huggingFacePipelineTag);

  final Modality modality;

  /// The Hugging Face Hub `pipeline_tag` for live open-model trends.
  final String huggingFacePipelineTag;

  static List<RankingTask> of(Modality modality) =>
      values.where((task) => task.modality == modality).toList();

  static RankingTask? byName(String name) {
    for (final task in values) {
      if (task.name == name) return task;
    }
    return null;
  }
}

/// One model on one leaderboard.
final class LeaderboardEntry {
  const LeaderboardEntry({
    required this.name,
    required this.score,
    required this.hasApi,
    this.creator,
    this.released,
    this.price,
    this.openWeights,
    this.note,
  });

  final String name;

  /// Null when the source does not name the creator.
  final String? creator;
  final double score;

  /// `YYYY-MM`, when known.
  final String? released;

  /// In the leaderboard's [Leaderboard.priceUnit]; null when not published.
  final double? price;

  /// True or false when the source says so; null when it does not.
  final bool? openWeights;

  /// Whether a public API exists today.
  final bool hasApi;
  final String? note;

  /// Stable across refreshes; used for comparison selections.
  String get key => '${creator ?? '-'}/$name';
}

/// A ranked list for one task, from one source.
final class Leaderboard {
  const Leaderboard({
    required this.task,
    required this.source,
    required this.sourceUrl,
    required this.metric,
    required this.verifiedOn,
    required this.entries,
    this.priceUnit,
  });

  final RankingTask task;
  final String source;
  final String sourceUrl;
  final Metric metric;
  final DateTime verifiedOn;
  final String? priceUnit;
  final List<LeaderboardEntry> entries;
}

/// Every leaderboard the app knows, as of [updatedOn].
final class Catalog {
  const Catalog({
    required this.schemaVersion,
    required this.updatedOn,
    required this.leaderboards,
    required this.origin,
  });

  final int schemaVersion;
  final DateTime updatedOn;
  final List<Leaderboard> leaderboards;

  /// Where this copy came from.
  final CatalogOrigin origin;

  Leaderboard? forTask(RankingTask task) {
    for (final board in leaderboards) {
      if (board.task == task) return board;
    }
    return null;
  }

  int ageInDays(DateTime now) => now.difference(updatedOn).inDays;
}

enum CatalogOrigin { bundled, cache, remote }

/// An open model trending on the Hugging Face Hub right now.
final class TrendingModel {
  const TrendingModel({
    required this.id,
    required this.likes,
    required this.downloads,
    required this.trendingScore,
    this.createdAt,
    this.libraryName,
  });

  /// `owner/name`.
  final String id;
  final int likes;
  final int downloads;
  final int trendingScore;
  final DateTime? createdAt;
  final String? libraryName;

  String get owner => id.contains('/') ? id.split('/').first : id;
  String get name => id.contains('/') ? id.substring(id.indexOf('/') + 1) : id;
  String get url => 'https://huggingface.co/$id';
}
