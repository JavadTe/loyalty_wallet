import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The choices a person can make on the Settings screen.
class AppSettings {
  /// Turn the screen up to full brightness while a card is open.
  final bool fullBrightness;

  const AppSettings({this.fullBrightness = true});

  AppSettings copyWith({bool? fullBrightness}) {
    return AppSettings(fullBrightness: fullBrightness ?? this.fullBrightness);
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

  @override
  Future<AppSettings> read() async {
    final preferences = await SharedPreferences.getInstance();

    return AppSettings(
      fullBrightness: preferences.getBool(fullBrightnessKey) ?? true,
    );
  }

  @override
  Future<void> write(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setBool(fullBrightnessKey, settings.fullBrightness);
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
