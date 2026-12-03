import 'dart:convert';

/// One Server-Sent Event.
final class SseEvent {
  const SseEvent({required this.data, this.event});

  final String? event;
  final String data;
}

/// Parses a `text/event-stream` body into events, following the WHATWG
/// rules for `event:` and `data:` fields. Comments and other fields are
/// ignored.
Stream<SseEvent> parseSse(Stream<List<int>> bytes) async* {
  String? event;
  final data = StringBuffer();
  var hasData = false;

  // bind() instead of transform(): works for Stream<Uint8List> too.
  final lines = const LineSplitter().bind(utf8.decoder.bind(bytes));
  await for (final line in lines) {
    if (line.isEmpty) {
      if (hasData) yield SseEvent(event: event, data: data.toString());
      event = null;
      data.clear();
      hasData = false;
      continue;
    }
    if (line.startsWith(':')) continue;

    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);

    switch (field) {
      case 'event':
        event = value;
      case 'data':
        if (hasData) data.write('\n');
        data.write(value);
        hasData = true;
    }
  }

  if (hasData) yield SseEvent(event: event, data: data.toString());
}

/// Parses newline-delimited JSON (one JSON value per line).
Stream<Object?> parseNdjson(Stream<List<int>> bytes) {
  return const LineSplitter()
      .bind(utf8.decoder.bind(bytes))
      .where((line) => line.trim().isNotEmpty)
      .map<Object?>((line) => jsonDecode(line));
}
