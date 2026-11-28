import 'package:flutter/foundation.dart';
import 'package:linked_notes/data/settings_store.dart';

/// Holds user preferences and persists them through a [SettingsStore].
class SettingsController extends ChangeNotifier {
  SettingsController(this._store);

  final SettingsStore _store;
  AppSettings _settings = const AppSettings();

  AppSettings get settings => _settings;
  ThemeChoice get theme => _settings.theme;

  Future<void> load() async {
    _settings = await _store.load();
    notifyListeners();
  }

  Future<void> setTheme(ThemeChoice theme) async {
    if (theme == _settings.theme) return;
    _settings = _settings.copyWith(theme: theme);
    notifyListeners();
    await _store.save(_settings);
  }

  /// Remembers that the welcome notes were created so they never return.
  Future<void> markWelcomeSeeded() async {
    if (_settings.welcomeSeeded) return;
    _settings = _settings.copyWith(welcomeSeeded: true);
    notifyListeners();
    await _store.save(_settings);
  }
}
