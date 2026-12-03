import 'dart:convert';
import 'dart:io';

import 'package:aihubi/core/catalog/data/catalog_codec.dart';
import 'package:aihubi/core/catalog/data/catalog_sources_impl.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/catalog_sources.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/catalog/presentation/catalog_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/fakes.dart';

void main() {
  group('Bundled catalog', () {
    final text = File('assets/data/catalog.json').readAsStringSync();
    final catalog = CatalogCodec.decode(text, origin: CatalogOrigin.bundled);

    test('has one leaderboard for every task', () {
      for (final task in RankingTask.values) {
        expect(catalog.forTask(task), isNotNull, reason: task.name);
        expect(catalog.forTask(task)!.entries, isNotEmpty, reason: task.name);
      }
    });

    test('every leaderboard links to an https source', () {
      for (final board in catalog.leaderboards) {
        expect(Uri.parse(board.sourceUrl).scheme, 'https');
      }
    });

    test('model keys are unique within each leaderboard', () {
      for (final board in catalog.leaderboards) {
        final keys = board.entries.map((e) => e.key).toList();
        expect(keys.toSet(), hasLength(keys.length), reason: board.task.name);
      }
    });
  });

  group('Codec', () {
    test('skips unknown tasks so old apps survive new data', () {
      final catalog = CatalogCodec.decode(
        jsonEncode({
          'schemaVersion': 1,
          'updatedOn': '2026-11-27',
          'leaderboards': [
            {
              'task': 'textToVideo',
              'source': 'S',
              'sourceUrl': 'https://example.com',
              'metric': 'elo',
              'entries': [
                {'name': 'A', 'score': 1100},
                {'name': 'Broken'},
              ],
            },
            {
              'task': 'textTo3d',
              'source': 'S',
              'sourceUrl': 'https://example.com',
              'metric': 'elo',
              'entries': <Object>[],
            },
          ],
        }),
        origin: CatalogOrigin.remote,
      );
      expect(catalog.leaderboards, hasLength(1));
      expect(catalog.leaderboards.single.entries, hasLength(1));
      expect(catalog.leaderboards.single.entries.single.hasApi, isTrue);
    });

    test('rejects a newer schema', () {
      expect(
        () => CatalogCodec.decode(
          jsonEncode({'schemaVersion': 99, 'updatedOn': '2026-11-27'}),
          origin: CatalogOrigin.remote,
        ),
        throwsA(isA<CatalogException>()),
      );
    });
  });

  group('Ranking', () {
    final video = board(RankingTask.textToVideo, [
      entry('C', 1100, price: 1, released: '2026-01'),
      entry('A', 1200, price: 9, released: '2026-05', openWeights: true),
      entry('B', 1150, hasApi: false, released: '2026-09'),
      entry('B2', 1150, price: 3, released: '2026-03'),
    ]);

    test('numbers strongest first and ties share a rank', () {
      final ranked = rankLeaderboard(video, const RankingQuery());
      expect(ranked.map((r) => r.entry.name), ['A', 'B', 'B2', 'C']);
      expect(ranked.map((r) => r.rank), [1, 2, 2, 4]);
      expect(ranked.first.relativeScore, 1.0);
      expect(ranked.last.relativeScore, 0.0);
    });

    test('lower is better for word error rate', () {
      final stt = board(RankingTask.speechToText, [
        entry('Worse', 2.3),
        entry('Better', 1.7),
      ], metric: Metric.wer);
      final ranked = rankLeaderboard(stt, const RankingQuery());
      expect(ranked.first.entry.name, 'Better');
    });

    test('filters keep the overall rank numbers', () {
      final open = rankLeaderboard(
        video,
        const RankingQuery(openWeightsOnly: true),
      );
      expect(open.single.entry.name, 'A');
      expect(open.single.rank, 1);

      final withApi = rankLeaderboard(video, const RankingQuery(apiOnly: true));
      expect(withApi.map((r) => r.rank), [1, 2, 4]);

      final search = rankLeaderboard(video, const RankingQuery(search: 'b2'));
      expect(search.single.rank, 2);
    });

    test('sorts by price and by release date', () {
      final cheapest = rankLeaderboard(
        video,
        const RankingQuery(sort: RankingSort.cheapest),
      );
      expect(cheapest.map((r) => r.entry.name), ['C', 'B2', 'A', 'B']);

      final newest = rankLeaderboard(
        video,
        const RankingQuery(sort: RankingSort.newest),
      );
      expect(newest.first.entry.name, 'B');
    });
  });

  group('Compare selection', () {
    test('holds up to three models from one task', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final compare = container.read(compareProvider.notifier);

      for (final key in ['a', 'b', 'c', 'd']) {
        compare.toggle(RankingTask.textToVideo, key);
      }
      expect(container.read(compareProvider).keys, ['a', 'b', 'c']);

      compare.toggle(RankingTask.textToVideo, 'b');
      expect(container.read(compareProvider).keys, ['a', 'c']);

      compare.toggle(RankingTask.textToImage, 'x');
      final selection = container.read(compareProvider);
      expect(selection.task, RankingTask.textToImage);
      expect(selection.keys, ['x']);
    });
  });

  group('Sources', () {
    test('remote catalog is downloaded and cached', () async {
      final body = File('assets/data/catalog.json').readAsStringSync();
      final cache = MemoryCatalogCache();
      final source = RemoteCatalogSource(
        MockClient((_) async => http.Response.bytes(utf8.encode(body), 200)),
        cache,
        url: 'https://example.com/catalog.json',
      );
      final catalog = await source.load();
      expect(catalog?.origin, CatalogOrigin.remote);
      expect(cache.stored, body);
    });

    test('no remote address means no remote catalog', () async {
      final source = RemoteCatalogSource(
        MockClient((_) async => http.Response('', 500)),
        MemoryCatalogCache(),
        url: '',
      );
      expect(await source.load(), isNull);
    });

    test('remote errors become CatalogException', () async {
      final source = RemoteCatalogSource(
        MockClient((_) async => http.Response('nope', 503)),
        MemoryCatalogCache(),
        url: 'https://example.com/catalog.json',
      );
      await expectLater(source.load(), throwsA(isA<CatalogException>()));
    });

    test('Hugging Face trending list is parsed', () {
      final models = HuggingFaceTrendingSource.parseTrending(
        jsonEncode([
          {
            'id': 'Org/Model-1',
            'likes': 2166,
            'downloads': 114921,
            'trendingScore': 58,
            'library_name': 'diffusers',
            'createdAt': '2026-05-03T00:33:24.000Z',
          },
          {'likes': 3},
        ]),
      );
      expect(models, hasLength(1));
      expect(models.single.owner, 'Org');
      expect(models.single.name, 'Model-1');
      expect(models.single.url, 'https://huggingface.co/Org/Model-1');
    });

    test('the newest catalog wins over the bundled one', () async {
      final container = ProviderContainer(
        overrides: offlineOverrides(
          cached: sampleCatalog(updatedOn: DateTime(2026, 12, 5)),
        ),
      );
      addTearDown(container.dispose);
      final state = await container.read(catalogProvider.future);
      expect(state.catalog.updatedOn, DateTime(2026, 12, 5));
    });
  });
}
