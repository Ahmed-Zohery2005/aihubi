import 'dart:async';

import 'package:aihubi/core/ai/domain/ai_failure.dart';

/// Completes when the consumer of a stream cancels its subscription.
final class CancelToken {
  final _completer = Completer<void>();

  bool get isCancelled => _completer.isCompleted;

  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (!_completer.isCompleted) _completer.complete();
  }
}

/// Builds a single-subscription stream whose producer starts on listen and
/// learns about cancellation through a [CancelToken].
///
/// Errors thrown by [produce] are converted with [mapError] and emitted
/// once, unless the subscription was already cancelled.
Stream<T> cancellableStream<T>({
  required Future<void> Function(CancelToken token, void Function(T) emit)
  produce,
  required AiFailure Function(Object error) mapError,
}) {
  final token = CancelToken();
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () async {
      try {
        await produce(token, controller.add);
      } catch (error) {
        if (!token.isCancelled) controller.addError(mapError(error));
      } finally {
        await controller.close();
      }
    },
    onCancel: token.cancel,
  );
  return controller.stream;
}
