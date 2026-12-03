import 'dart:async';

import 'package:aihubi/core/catalog/data/catalog_sources_impl.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/catalog_sources.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

// ------------------------------------------------------------ dependencies

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final catalogCacheProvider = Provider<CatalogCache>(
  (ref) => const FileCatalogCache(),
);

final bundledCatalogSourceProvider = Provider<CatalogSource>(
  (ref) => BundledCatalogSource(rootBundle),
);

final cachedCatalogSourceProvider = Provider<CatalogSource>(
  (ref) => CachedCatalogSource(ref.watch(catalogCacheProvider)),
);

final remoteCatalogSourceProvider = Provider<CatalogSource>(
  (ref) => RemoteCatalogSource(
    ref.watch(httpClientProvider),
    ref.watch(catalogCacheProvider),
    url: CatalogConfig.remoteCatalogUrl,
  ),
);

final trendingSourceProvider = Provider<TrendingSource>(
  (ref) => HuggingFaceTrendingSource(ref.watch(httpClientProvider)),
);

/// "Now", injectable so tests and the staleness banner agree.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

// ------------------------------------------------------------ catalog

final class CatalogState {
  const CatalogState({
    required this.catalog,
    this.refreshing = false,
    this.refreshError,
    this.lastChecked,
  });

  final Catalog catalog;
  final bool refreshing;

  /// Why the last online check failed, if it did.
  final String? refreshError;
  final DateTime? lastChecked;

  CatalogState copyWith({
    Catalog? catalog,
    bool? refreshing,
    String? refreshError,
    bool clearError = false,
    DateTime? lastChecked,
  }) {
    return CatalogState(
      catalog: catalog ?? this.catalog,
      refreshing: refreshing ?? this.refreshing,
      refreshError: clearError ? null : refreshError ?? this.refreshError,
      lastChecked: lastChecked ?? this.lastChecked,
    );
  }
}

/// Loads the newest catalog available: bundled, cached or remote.
class CatalogController extends AsyncNotifier<CatalogState> {
  @override
  Future<CatalogState> build() async {
    final bundled = await ref.read(bundledCatalogSourceProvider).load();
    final cached = await ref.read(cachedCatalogSourceProvider).load();
    final catalog = _newest(bundled, cached);
    if (catalog == null) {
      throw const CatalogException('No leaderboard data is available.');
    }
    // Check for a newer published catalog without blocking the first frame.
    unawaited(Future<void>.delayed(Duration.zero, refresh));
    return CatalogState(catalog: catalog);
  }

  /// Looks for a newer published catalog.
  Future<void> refresh() async {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null || current.refreshing) return;
    state = AsyncData(current.copyWith(refreshing: true, clearError: true));

    String? error;
    Catalog? remote;
    try {
      remote = await ref.read(remoteCatalogSourceProvider).load();
    } on CatalogException catch (e) {
      error = e.message;
    }
    if (!ref.mounted) return;

    final latest = state.value ?? current;
    state = AsyncData(
      latest.copyWith(
        catalog: _newest(latest.catalog, remote),
        refreshing: false,
        refreshError: error,
        lastChecked: ref.read(clockProvider)(),
      ),
    );
  }

  static Catalog? _newest(Catalog? a, Catalog? b) {
    if (a == null) return b;
    if (b == null) return a;
    return b.updatedOn.isAfter(a.updatedOn) ? b : a;
  }
}

final catalogProvider = AsyncNotifierProvider<CatalogController, CatalogState>(
  CatalogController.new,
);

/// Live trending open models for a task. Invalidate to refresh.
final trendingProvider = FutureProvider.family<List<TrendingModel>, RankingTask>(
  (ref, task) => ref.read(trendingSourceProvider).trending(task),
);

// ------------------------------------------------------------ browsing

/// Which task and view a modality screen shows.
final class ModalityView {
  const ModalityView({required this.task, this.showTrending = false});

  final RankingTask task;

  /// True for the live Hugging Face list, false for the leaderboard.
  final bool showTrending;
}

class ModalityViewController extends Notifier<ModalityView> {
  ModalityViewController(this.modality);

  final Modality modality;

  @override
  ModalityView build() => ModalityView(task: RankingTask.of(modality).first);

  void selectTask(RankingTask task) =>
      state = ModalityView(task: task, showTrending: state.showTrending);

  void setTrending(bool value) =>
      state = ModalityView(task: state.task, showTrending: value);
}

final modalityViewProvider =
    NotifierProvider.family<ModalityViewController, ModalityView, Modality>(
      ModalityViewController.new,
    );

class RankingQueryController extends Notifier<RankingQuery> {
  RankingQueryController(this.task);

  final RankingTask task;

  @override
  RankingQuery build() => const RankingQuery();

  void toggleOpenWeights() =>
      state = state.copyWith(openWeightsOnly: !state.openWeightsOnly);

  void toggleApiOnly() => state = state.copyWith(apiOnly: !state.apiOnly);

  void setSort(RankingSort sort) => state = state.copyWith(sort: sort);

  void setSearch(String text) => state = state.copyWith(search: text);

  void reset() => state = const RankingQuery();
}

final rankingQueryProvider =
    NotifierProvider.family<RankingQueryController, RankingQuery, RankingTask>(
      RankingQueryController.new,
    );

/// The filtered, numbered list for a task. Empty while the catalog loads.
final rankedEntriesProvider = Provider.family<List<RankedEntry>, RankingTask>((
  ref,
  task,
) {
  final board = ref.watch(catalogProvider).value?.catalog.forTask(task);
  if (board == null) return const [];
  return rankLeaderboard(board, ref.watch(rankingQueryProvider(task)));
});

// ------------------------------------------------------------ compare

final class CompareSelection {
  const CompareSelection({this.task, this.keys = const []});

  /// Comparisons stay within one leaderboard.
  final RankingTask? task;
  final List<String> keys;

  static const maxModels = 3;

  bool contains(String key) => keys.contains(key);
  bool get isFull => keys.length >= maxModels;
}

class CompareController extends Notifier<CompareSelection> {
  @override
  CompareSelection build() => const CompareSelection();

  /// Adds or removes a model. Picking from another task starts over.
  void toggle(RankingTask task, String key) {
    final current = state.task == task ? state.keys : const <String>[];
    if (current.contains(key)) {
      final rest = [...current]..remove(key);
      state = CompareSelection(task: rest.isEmpty ? null : task, keys: rest);
      return;
    }
    if (current.length >= CompareSelection.maxModels) return;
    state = CompareSelection(task: task, keys: [...current, key]);
  }

  void clear() => state = const CompareSelection();
}

final compareProvider = NotifierProvider<CompareController, CompareSelection>(
  CompareController.new,
);
