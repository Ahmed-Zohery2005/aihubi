import 'dart:convert';

/// Small, cast-free accessors for decoded JSON.
Object? tryDecodeJson(String source) {
  if (source.trim().isEmpty) return null;
  try {
    return jsonDecode(source);
  } on FormatException {
    return null;
  }
}

Map<String, Object?>? jsonMap(Object? value) =>
    value is Map<String, Object?> ? value : null;

List<Object?>? jsonList(Object? value) => value is List<Object?> ? value : null;

String? jsonString(Object? value) => value is String ? value : null;

int? jsonInt(Object? value) => switch (value) {
  final int v => v,
  final num v => v.toInt(),
  _ => null,
};

double? jsonDouble(Object? value) => value is num ? value.toDouble() : null;

bool? jsonBool(Object? value) => value is bool ? value : null;

/// Reads a nested value: `jsonPath(json, ['error', 'message'])`.
Object? jsonPath(Object? root, List<Object> path) {
  Object? current = root;
  for (final segment in path) {
    if (segment is String) {
      current = jsonMap(current)?[segment];
    } else if (segment is int) {
      final list = jsonList(current);
      if (list == null || segment < 0 || segment >= list.length) return null;
      current = list[segment];
    } else {
      return null;
    }
    if (current == null) return null;
  }
  return current;
}
