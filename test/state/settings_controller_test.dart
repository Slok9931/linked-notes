import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/data/settings_store.dart';
import 'package:linked_notes/state/settings_controller.dart';

void main() {
  test('loads, changes and persists the theme', () async {
    final store = MemorySettingsStore(
      const AppSettings(theme: ThemeChoice.dark),
    );
    final c = SettingsController(store);
    await c.load();
    expect(c.theme, ThemeChoice.dark);

    var notified = 0;
    c.addListener(() => notified++);
    await c.setTheme(ThemeChoice.light);
    await c.setTheme(ThemeChoice.light);
    expect(notified, 1);
    expect((await store.load()).theme, ThemeChoice.light);
  });
}
