/// Converts data coming from Firestore into plain Dart types.
///
/// When compiled to WebAssembly, every number coming from JavaScript is a
/// [double] (even whole numbers), and maps may not be typed as
/// `Map<String, dynamic>`. The deserialization code expects whole numbers as
/// [int] and maps as `Map<String, dynamic>`, so this normalizes them.
dynamic normalizeCloudData(dynamic value) {
  if (value is double && value == value.truncateToDouble() && value.isFinite) {
    return value.toInt();
  }
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        entry.key.toString(): normalizeCloudData(entry.value),
    };
  }
  if (value is List) return value.map(normalizeCloudData).toList();
  return value;
}
