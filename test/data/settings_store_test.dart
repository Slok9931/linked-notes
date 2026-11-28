import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linked_notes/data/settings_store.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('linked_notes_settings_');
  });

  tearDown(() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  });

  test('defaults when the file does not exist', () async {
    final store = JsonFileSettingsStore(File('${dir.path}/s/settings.json'));
    expect((await store.load()).theme, ThemeChoice.system);
  });

  test('save then load round-trips', () async {
    final store = JsonFileSettingsStore(File('${dir.path}/s/settings.json'));
    await store.save(
      const AppSettings(theme: ThemeChoice.dark, welcomeSeeded: true),
    );
    final loaded = await store.load();
    expect(loaded.theme, ThemeChoice.dark);
    expect(loaded.welcomeSeeded, isTrue);
  });

  test('corrupt or unknown values fall back to defaults', () async {
    final file = File('${dir.path}/settings.json')..writeAsStringSync('{{{');
    expect(
      (await JsonFileSettingsStore(file).load()).theme,
      ThemeChoice.system,
    );
    file.writeAsStringSync('{"theme":"neon"}');
    expect(
      (await JsonFileSettingsStore(file).load()).theme,
      ThemeChoice.system,
    );
  });

  test('memory store keeps the last saved value', () async {
    final store = MemorySettingsStore();
    await store.save(const AppSettings(theme: ThemeChoice.light));
    expect((await store.load()).theme, ThemeChoice.light);
  });
}
