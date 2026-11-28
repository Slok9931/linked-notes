import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/core/text/dates.dart';
import 'package:linked_notes/core/text/preview.dart';

void main() {
  group('plainPreview', () {
    test('strips block markers, emphasis and link brackets', () {
      const md =
          '# Title\n\n- [ ] do **this** with [[Note|alias]] and [[Other]]';
      expect(plainPreview(md), 'Title do this with alias and Other');
    });

    test('skips fenced code', () {
      expect(plainPreview('```\nsecret\n```\nvisible'), 'visible');
    });

    test('truncates long text with an ellipsis', () {
      final p = plainPreview('word ' * 100, maxLength: 20);
      expect(p.endsWith('…'), isTrue);
      expect(p.length, lessThanOrEqualTo(21));
    });

    test('empty body gives empty preview', () {
      expect(plainPreview('\n\n'), '');
    });
  });

  group('formatShortDate', () {
    final now = DateTime(2025, 6, 15, 12);

    test('today, yesterday and older dates', () {
      expect(formatShortDate(DateTime(2025, 6, 15, 1), now), 'Today');
      expect(formatShortDate(DateTime(2025, 6, 14, 23), now), 'Yesterday');
      expect(formatShortDate(DateTime(2025, 3, 4), now), 'Mar 4');
      expect(formatShortDate(DateTime(2024, 12, 31), now), 'Dec 31, 2024');
    });
  });
}
