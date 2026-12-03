import 'package:aihubi/core/catalog/domain/catalog_models.dart';

enum RankingSort { rank, cheapest, newest }

/// Filters a developer applies to a leaderboard.
final class RankingQuery {
  const RankingQuery({
    this.openWeightsOnly = false,
    this.apiOnly = false,
    this.sort = RankingSort.rank,
    this.search = '',
  });

  final bool openWeightsOnly;
  final bool apiOnly;
  final RankingSort sort;

  /// Case-insensitive match on model or creator.
  final String search;

  bool get isDefault =>
      !openWeightsOnly && !apiOnly && sort == RankingSort.rank && search.isEmpty;

  RankingQuery copyWith({
    bool? openWeightsOnly,
    bool? apiOnly,
    RankingSort? sort,
    String? search,
  }) {
    return RankingQuery(
      openWeightsOnly: openWeightsOnly ?? this.openWeightsOnly,
      apiOnly: apiOnly ?? this.apiOnly,
      sort: sort ?? this.sort,
      search: search ?? this.search,
    );
  }
}

/// An entry with its position on the full leaderboard.
final class RankedEntry {
  const RankedEntry({
    required this.rank,
    required this.entry,
    required this.relativeScore,
  });

  /// 1-based. Ties share a rank ("1, 2, 2, 4").
  final int rank;
  final LeaderboardEntry entry;

  /// 0..1, where 1 is the leader and 0 the last place on the board.
  final double relativeScore;

  String get key => entry.key;
}

/// Ranks the whole board by score, then applies [query]. The rank number
/// always reflects the full leaderboard, so filtering never renumbers.
List<RankedEntry> rankLeaderboard(Leaderboard board, RankingQuery query) {
  final better = board.metric.higherIsBetter;
  // Stable sort: equal scores keep the source's order.
  final indexed = board.entries.indexed.toList()
    ..sort((a, b) {
      final byScore = better
          ? b.$2.score.compareTo(a.$2.score)
          : a.$2.score.compareTo(b.$2.score);
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });
  final sorted = [for (final (_, entry) in indexed) entry];

  final best = sorted.isEmpty ? 0.0 : sorted.first.score;
  final worst = sorted.isEmpty ? 0.0 : sorted.last.score;
  final span = (best - worst).abs();

  final ranked = <RankedEntry>[];
  for (var i = 0; i < sorted.length; i++) {
    final entry = sorted[i];
    final rank = i > 0 && sorted[i - 1].score == entry.score
        ? ranked[i - 1].rank
        : i + 1;
    final relative = span == 0 ? 1.0 : 1 - (entry.score - best).abs() / span;
    ranked.add(RankedEntry(rank: rank, entry: entry, relativeScore: relative));
  }

  final needle = query.search.trim().toLowerCase();
  final filtered = ranked.where((item) {
    final entry = item.entry;
    if (query.openWeightsOnly && entry.openWeights != true) return false;
    if (query.apiOnly && !entry.hasApi) return false;
    if (needle.isNotEmpty &&
        !entry.name.toLowerCase().contains(needle) &&
        !(entry.creator?.toLowerCase().contains(needle) ?? false)) {
      return false;
    }
    return true;
  }).toList();

  switch (query.sort) {
    case RankingSort.rank:
      break;
    case RankingSort.cheapest:
      filtered.sort((a, b) {
        final pa = a.entry.price;
        final pb = b.entry.price;
        if (pa == null && pb == null) return a.rank.compareTo(b.rank);
        if (pa == null) return 1;
        if (pb == null) return -1;
        final byPrice = pa.compareTo(pb);
        return byPrice != 0 ? byPrice : a.rank.compareTo(b.rank);
      });
    case RankingSort.newest:
      filtered.sort((a, b) {
        final ra = a.entry.released ?? '';
        final rb = b.entry.released ?? '';
        final byDate = rb.compareTo(ra);
        return byDate != 0 ? byDate : a.rank.compareTo(b.rank);
      });
  }
  return filtered;
}
