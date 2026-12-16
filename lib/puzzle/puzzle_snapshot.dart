import 'package:flutter/foundation.dart';

int? snapshotInt(Map<String, dynamic>? snapshot, String key) {
  final value = snapshot?[key];
  if (value == null) return null;
  if (value is int) return value;
  debugPrint('Ignoring invalid puzzle snapshot field "$key".');
  return null;
}

bool? snapshotBool(Map<String, dynamic>? snapshot, String key) {
  final value = snapshot?[key];
  if (value == null) return null;
  if (value is bool) return value;
  debugPrint('Ignoring invalid puzzle snapshot field "$key".');
  return null;
}

List<int?>? snapshotSlots(
  Map<String, dynamic>? snapshot,
  String key,
  int length,
) {
  final value = snapshot?[key];
  if (value == null) return null;
  if (value is List &&
      value.length == length &&
      value.every((slot) =>
          slot == null || slot is int && slot >= 0 && slot < length) &&
      value.whereType<int>().toSet().length == value.whereType<int>().length) {
    return value.cast<int?>();
  }
  debugPrint('Ignoring invalid puzzle snapshot field "$key".');
  return null;
}

List<int>? snapshotInts(
  Map<String, dynamic>? snapshot,
  String key, {
  int? length,
}) {
  final value = snapshot?[key];
  if (value == null) return null;
  if (value is List &&
      (length == null || value.length == length) &&
      value.every((item) => item is int)) {
    return value.cast<int>();
  }
  debugPrint('Ignoring invalid puzzle snapshot field "$key".');
  return null;
}

List<String?>? snapshotNullableStrings(
  Map<String, dynamic>? snapshot,
  String key,
  int length,
) {
  final value = snapshot?[key];
  if (value == null) return null;
  if (value is List &&
      value.length == length &&
      value.every((item) => item == null || item is String)) {
    return value.cast<String?>();
  }
  debugPrint('Ignoring invalid puzzle snapshot field "$key".');
  return null;
}
