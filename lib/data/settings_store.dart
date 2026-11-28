import 'dart:convert';
import 'dart:io';

/// User-selectable theme mode (kept independent of Flutter).
enum ThemeChoice { system, light, dark }

/// Persisted user preferences.
class AppSettings {
  const AppSettings({
    this.theme = ThemeChoice.system,
    this.welcomeSeeded = false,
  });

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final name = json['theme'];
    return AppSettings(
      theme: ThemeChoice.values.firstWhere(
        (t) => t.name == name,
        orElse: () => ThemeChoice.system,
      ),
      welcomeSeeded: json['welcomeSeeded'] == true,
    );
  }

  final ThemeChoice theme;

  /// Whether the welcome notes were already created on first launch.
  final bool welcomeSeeded;

  AppSettings copyWith({ThemeChoice? theme, bool? welcomeSeeded}) =>
      AppSettings(
        theme: theme ?? this.theme,
        welcomeSeeded: welcomeSeeded ?? this.welcomeSeeded,
      );

  Map<String, Object?> toJson() => <String, Object?>{
    'theme': theme.name,
    'welcomeSeeded': welcomeSeeded,
  };
}

/// Storage abstraction for [AppSettings].
abstract class SettingsStore {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

/// Keeps settings in memory (tests, previews).
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async => _settings = settings;
}

/// Stores settings as a small JSON file.
class JsonFileSettingsStore implements SettingsStore {
  const JsonFileSettingsStore(this.file);

  final File file;

  @override
  Future<AppSettings> load() async {
    try {
      if (!file.existsSync()) return const AppSettings();
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded.cast<String, Object?>());
      }
    } on FormatException {
      // Fall through to defaults.
    } on FileSystemException {
      // Fall through to defaults.
    }
    return const AppSettings();
  }

  @override
  Future<void> save(AppSettings settings) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(settings.toJson()), flush: true);
  }
}
