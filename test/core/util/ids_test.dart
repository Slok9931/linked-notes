import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/util/ids.dart';

void main() {
  test('generateId produces unique non-empty ids', () {
    final ids = <String>{for (var i = 0; i < 2000; i++) generateId()};
    expect(ids.length, 2000);
    expect(ids.every((id) => id.isNotEmpty), isTrue);
  });
}
