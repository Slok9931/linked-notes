import 'dart:math';

final Random _random = Random();
int _counter = 0;

/// Generates a short, sortable-ish unique id such as `lq3k9x2-4f8a-0`.
///
/// Combines the current time, random bits and a process-local counter so two
/// ids created in the same microsecond still differ.
String generateId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final rand = _random.nextInt(0xFFFF).toRadixString(16).padLeft(4, '0');
  final count = (_counter++).toRadixString(36);
  return '$time-$rand-$count';
}
