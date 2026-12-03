import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aihubi/core/ai/data/http/json.dart';
import 'package:aihubi/core/ai/domain/ai_failure.dart';
import 'package:http/http.dart' as http;

/// HTTP helper shared by all providers: JSON calls with real timeouts,
/// abortable streaming requests, and one place that turns status codes and
/// exceptions into [AiFailure]s.
///
/// Request and response headers are never logged, because they carry keys.
final class ProviderHttp {
  ProviderHttp(
    this._client, {
    required this.providerName,
    required this.credentialOwnerId,
  });

  final http.Client _client;
  final String providerName;
  final String? credentialOwnerId;

  static const defaultTimeout = Duration(seconds: 60);
  static const downloadTimeout = Duration(minutes: 5);

  Future<Object?> getJson(
    Uri uri, {
    Map<String, String> headers = const {},
    Duration timeout = defaultTimeout,
  }) async {
    final body = await _sendForBody(
      'GET',
      uri,
      headers: {'accept': 'application/json', ...headers},
      timeout: timeout,
    );
    return _decode(utf8.decode(body));
  }

  Future<Object?> postJson(
    Uri uri,
    Object body, {
    Map<String, String> headers = const {},
    Duration timeout = defaultTimeout,
  }) async {
    final response = await _sendForBody(
      'POST',
      uri,
      headers: {
        'content-type': 'application/json',
        'accept': 'application/json',
        ...headers,
      },
      body: utf8.encode(jsonEncode(body)),
      timeout: timeout,
    );
    return _decode(utf8.decode(response));
  }

  /// Sends raw bytes (e.g. an image) and decodes a JSON answer.
  Future<Object?> postBytes(
    Uri uri,
    List<int> bytes, {
    required String contentType,
    Map<String, String> headers = const {},
    Duration timeout = defaultTimeout,
  }) async {
    final response = await _sendForBody(
      'POST',
      uri,
      headers: {
        'content-type': contentType,
        'accept': 'application/json',
        ...headers,
      },
      body: bytes,
      timeout: timeout,
    );
    return _decode(utf8.decode(response));
  }

  Future<List<int>> getBytes(
    Uri uri, {
    Map<String, String> headers = const {},
    Duration timeout = downloadTimeout,
  }) {
    return _sendForBody('GET', uri, headers: headers, timeout: timeout);
  }

  /// Opens a streaming request. The returned response has a 2xx status;
  /// any other status is turned into an [AiFailure] before returning.
  ///
  /// Completing [abortTrigger] aborts the request at any point, including
  /// while the body is streaming.
  Future<http.StreamedResponse> openStream(
    Uri uri, {
    required Object body,
    required Future<void> abortTrigger,
    Map<String, String> headers = const {},
  }) async {
    final connectAbort = Completer<void>();
    final connectTimer = Timer(defaultTimeout, () {
      if (!connectAbort.isCompleted) connectAbort.complete();
    });

    final request =
        http.AbortableRequest(
            'POST',
            uri,
            abortTrigger: Future.any([abortTrigger, connectAbort.future]),
          )
          ..headers.addAll({
            'content-type': 'application/json',
            'accept': 'text/event-stream, application/x-ndjson',
            ...headers,
          })
          ..bodyBytes = utf8.encode(jsonEncode(body));

    try {
      final response = await _client.send(request);
      connectTimer.cancel();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return response;
      }
      final errorBody = await response.stream.bytesToString();
      throw failureFor(response.statusCode, errorBody, response.headers);
    } on http.RequestAbortedException {
      if (connectAbort.isCompleted) {
        throw NetworkFailure('$providerName took too long to respond.');
      }
      rethrow;
    } finally {
      connectTimer.cancel();
    }
  }

  Future<List<int>> _sendForBody(
    String method,
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
    List<int>? body,
  }) async {
    final abort = Completer<void>();
    final timer = Timer(timeout, () {
      if (!abort.isCompleted) abort.complete();
    });

    final request = http.AbortableRequest(
      method,
      uri,
      abortTrigger: abort.future,
    )..headers.addAll(headers);
    if (body != null) request.bodyBytes = body;

    try {
      final response = await _client.send(request);
      final bytes = await response.stream.toBytes();
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return bytes;
      }
      throw failureFor(
        response.statusCode,
        utf8.decode(bytes, allowMalformed: true),
        response.headers,
      );
    } on http.RequestAbortedException {
      throw NetworkFailure('$providerName took too long to respond.');
    } catch (error) {
      throw failureFromError(error);
    } finally {
      timer.cancel();
    }
  }

  Object? _decode(String body) {
    if (body.trim().isEmpty) return null;
    final decoded = tryDecodeJson(body);
    if (decoded == null) {
      throw ProviderFailure('$providerName sent a response Aihubi could not read.');
    }
    return decoded;
  }

  /// Maps an HTTP error response to an [AiFailure].
  AiFailure failureFor(
    int statusCode,
    String body,
    Map<String, String> headers,
  ) {
    final detail = errorMessageFrom(body);
    final suffix = detail == null ? '' : ' $detail';

    switch (statusCode) {
      case 401:
      case 403:
        final owner = credentialOwnerId;
        final message = 'The $providerName key was rejected.$suffix';
        return owner == null
            ? ProviderFailure(message, statusCode: statusCode)
            : InvalidCredential(owner, message);
      case 404:
        return UnsupportedRequest(
          'This model is not available on $providerName for your key.$suffix',
        );
      case 408:
        return NetworkFailure('$providerName timed out.$suffix');
      case 413:
        return const UnsupportedRequest('The input is too large for this model.');
      case 429:
        return RateLimited(
          '$providerName is rate limiting this key or the quota is used up.'
          '$suffix',
          retryAfter: _retryAfter(headers),
        );
      case 400:
      case 422:
        if (detail != null && _looksLikeSafetyBlock(detail)) {
          return ContentBlocked(detail);
        }
        return UnsupportedRequest(detail ?? '$providerName rejected the request.');
    }
    if (statusCode >= 500) {
      return ProviderFailure(
        '$providerName is having trouble right now ($statusCode). '
        'Try again in a moment.',
        statusCode: statusCode,
      );
    }
    return ProviderFailure(
      detail ?? '$providerName returned status $statusCode.',
      statusCode: statusCode,
    );
  }

  /// Maps any thrown object to an [AiFailure].
  AiFailure failureFromError(Object error) {
    return switch (error) {
      final AiFailure failure => failure,
      TimeoutException() => NetworkFailure(
        '$providerName took too long to respond.',
      ),
      SocketException() => NetworkFailure(
        "Couldn't reach $providerName. Check your connection.",
      ),
      HandshakeException() => NetworkFailure(
        "Couldn't open a secure connection to $providerName.",
      ),
      http.ClientException() => NetworkFailure(
        "Couldn't reach $providerName. Check your connection.",
      ),
      FormatException() => ProviderFailure(
        '$providerName sent a response Aihubi could not read.',
      ),
      _ => ProviderFailure('Unexpected error while talking to $providerName.'),
    };
  }

  static Duration? _retryAfter(Map<String, String> headers) {
    final raw = headers['retry-after'];
    final seconds = raw == null ? null : int.tryParse(raw.trim());
    return seconds == null ? null : Duration(seconds: seconds);
  }

  static bool _looksLikeSafetyBlock(String message) {
    final lower = message.toLowerCase();
    return lower.contains('safety') ||
        lower.contains('blocked') ||
        lower.contains('moderation') ||
        lower.contains('content policy');
  }
}

/// Pulls a human-readable message out of the common error body shapes:
/// `{"error": {"message": ...}}`, `{"error": "..."}`, `{"message": ...}`,
/// `{"detail": ...}`.
String? errorMessageFrom(String body) {
  final json = tryDecodeJson(body);
  final candidates = [
    jsonPath(json, ['error', 'message']),
    jsonPath(json, ['error']),
    jsonPath(json, ['message']),
    jsonPath(json, ['detail']),
    jsonPath(json, ['failure']),
    jsonPath(json, [0, 'error', 'message']),
  ];
  for (final candidate in candidates) {
    final text = jsonString(candidate);
    if (text != null && text.trim().isNotEmpty) return _clip(text.trim());
  }
  final trimmed = body.trim();
  if (json == null && trimmed.isNotEmpty && trimmed.length < 200) {
    return trimmed;
  }
  return null;
}

String _clip(String text) =>
    text.length <= 280 ? text : '${text.substring(0, 277)}...';
