import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The choices a person can make on the Settings screen.
class AppSettings {
  /// Turn the screen up to full brightness while a card is open.
  final bool fullBrightness;

  /// Stop the screen from locking while a card is open.
  final bool keepScreenAwake;

  /// Follow the phone, or always use light or dark mode.
  final ThemeMode themeMode;

  const AppSettings({
    this.fullBrightness = true,
    this.keepScreenAwake = true,
    this.themeMode = ThemeMode.system,
  });

  AppSettings copyWith({
    bool? fullBrightness,
    bool? keepScreenAwake,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      fullBrightness: fullBrightness ?? this.fullBrightness,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

/// Where settings are kept. Tests use an in-memory version.
abstract class SettingsStore {
  Future<AppSettings> read();

  Future<void> write(AppSettings settings);
}

/// Keeps settings on this phone only, using shared preferences.
class SharedPreferencesSettingsStore implements SettingsStore {
  static const fullBrightnessKey = 'settings_full_brightness';
  static const keepScreenAwakeKey = 'settings_keep_screen_awake';
  static const themeModeKey = 'settings_theme_mode';

  @override
  Future<AppSettings> read() async {
    final preferences = await SharedPreferences.getInstance();

    return AppSettings(
      fullBrightness: preferences.getBool(fullBrightnessKey) ?? true,
      keepScreenAwake: preferences.getBool(keepScreenAwakeKey) ?? true,
      themeMode: _themeModeFrom(preferences.getString(themeModeKey)),
    );
  }

  @override
  Future<void> write(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setBool(fullBrightnessKey, settings.fullBrightness);
    await preferences.setBool(keepScreenAwakeKey, settings.keepScreenAwake);
    await preferences.setString(themeModeKey, settings.themeMode.name);
  }

  static ThemeMode _themeModeFrom(String? name) {
    for (final mode in ThemeMode.values) {
      if (mode.name == name) return mode;
    }

    return ThemeMode.system;
  }
}

/// Holds the current settings and tells listeners when they change.
///
/// If settings cannot be read or saved, the defaults are used and the app
/// carries on. A settings problem must never stop the wallet from opening.
class SettingsController extends ChangeNotifier {
  final SettingsStore _store;
  AppSettings _settings = const AppSettings();
  bool _disposed = false;

  SettingsController(this._store);

  AppSettings get settings => _settings;

  Future<void> load() async {
    try {
      _settings = await _store.read();
    } catch (_) {
      // Keep the defaults.
    }

    if (!_disposed) notifyListeners();
  }

  Future<void> update(AppSettings newSettings) async {
    _settings = newSettings;
    notifyListeners();

    try {
      await _store.write(newSettings);
    } catch (_) {
      // The change still applies until the app is closed.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
