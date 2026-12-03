import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aihubi/core/catalog/data/catalog_codec.dart';
import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/catalog_sources.dart';
import 'package:aihubi/core/net/json.dart';
import 'package:flutter/services.dart' show AssetBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Where a newer catalog is published. Leave empty to use only the copy
/// bundled with the app; set it to the raw URL of `assets/data/catalog.json`
/// in your repository to update every installed app without a release.
abstract final class CatalogConfig {
  static const remoteCatalogUrl = String.fromEnvironment('AIHUBI_CATALOG_URL');

  static const bundledAsset = 'assets/data/catalog.json';
  static const requestTimeout = Duration(seconds: 15);
}

/// The snapshot shipped inside the app. Always available, works offline.
final class BundledCatalogSource implements CatalogSource {
  const BundledCatalogSource(this._bundle);

  final AssetBundle _bundle;

  @override
  Future<Catalog> load() async {
    final text = await _bundle.loadString(CatalogConfig.bundledAsset);
    return CatalogCodec.decode(text, origin: CatalogOrigin.bundled);
  }
}

/// The last remote catalog that was downloaded successfully.
final class CachedCatalogSource implements CatalogSource {
  const CachedCatalogSource(this._cache);

  final CatalogCache _cache;

  @override
  Future<Catalog?> load() async {
    final text = await _cache.read();
    if (text == null) return null;
    try {
      return CatalogCodec.decode(text, origin: CatalogOrigin.cache);
    } on CatalogException {
      return null;
    }
  }
}

/// Downloads the published catalog and caches it when it is valid.
final class RemoteCatalogSource implements CatalogSource {
  const RemoteCatalogSource(this._client, this._cache, {required this.url});

  final http.Client _client;
  final CatalogCache _cache;
  final String url;

  @override
  Future<Catalog?> load() async {
    if (url.trim().isEmpty) return null;
    final http.Response response;
    try {
      response = await _client
          .get(Uri.parse(url))
          .timeout(CatalogConfig.requestTimeout);
    } on TimeoutException {
      throw const CatalogException('The catalog server took too long.');
    } on Exception {
      throw const CatalogException("Couldn't reach the catalog server.");
    }
    if (response.statusCode != 200) {
      throw CatalogException(
        'The catalog server answered ${response.statusCode}.',
      );
    }
    final text = utf8.decode(response.bodyBytes);
    final catalog = CatalogCodec.decode(text, origin: CatalogOrigin.remote);
    await _cache.write(text);
    return catalog;
  }
}

/// Stores the cached catalog in the app's private support folder.
final class FileCatalogCache implements CatalogCache {
  const FileCatalogCache();

  static const _fileName = 'catalog_cache.json';

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  @override
  Future<String?> read() async {
    try {
      final file = await _file();
      return await file.exists() ? await file.readAsString() : null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<void> write(String json) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      await file.writeAsString(json, flush: true);
    } on FileSystemException {
      // A failed cache write only costs a re-download next time.
    }
  }
}

/// Open models trending on the Hugging Face Hub, through its public API.
final class HuggingFaceTrendingSource implements TrendingSource {
  const HuggingFaceTrendingSource(this._client);

  final http.Client _client;

  static const _endpoint = 'https://huggingface.co/api/models';

  @override
  Future<List<TrendingModel>> trending(
    RankingTask task, {
    int limit = 20,
  }) async {
    final uri = Uri.parse(_endpoint).replace(
      queryParameters: {
        'pipeline_tag': task.huggingFacePipelineTag,
        'sort': 'trendingScore',
        'limit': '$limit',
      },
    );
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(CatalogConfig.requestTimeout);
    } on TimeoutException {
      throw const CatalogException('Hugging Face took too long to answer.');
    } on Exception {
      throw const CatalogException("Couldn't reach Hugging Face.");
    }
    if (response.statusCode != 200) {
      throw CatalogException('Hugging Face answered ${response.statusCode}.');
    }
    return parseTrending(utf8.decode(response.bodyBytes));
  }

  /// Parses the Hub's model list. Public for tests.
  static List<TrendingModel> parseTrending(String body) {
    final items = jsonList(tryDecodeJson(body)) ?? const [];
    return [
      for (final item in items)
        if (jsonString(jsonPath(item, ['id'])) case final id?)
          TrendingModel(
            id: id,
            likes: jsonInt(jsonPath(item, ['likes'])) ?? 0,
            downloads: jsonInt(jsonPath(item, ['downloads'])) ?? 0,
            trendingScore: jsonInt(jsonPath(item, ['trendingScore'])) ?? 0,
            createdAt: DateTime.tryParse(
              jsonString(jsonPath(item, ['createdAt'])) ?? '',
            ),
            libraryName: jsonString(jsonPath(item, ['library_name'])),
          ),
    ];
  }
}
