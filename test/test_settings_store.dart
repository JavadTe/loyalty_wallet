import 'package:loyalty_wallet/app_settings.dart';

/// Keeps settings in memory so tests never touch the real phone storage.
class MemorySettingsStore implements SettingsStore {
  AppSettings current;
  AppSettings? lastSaved;

  MemorySettingsStore({this.current = const AppSettings()});

  @override
  Future<AppSettings> read() async => current;

  @override
  Future<void> write(AppSettings settings) async {
    current = settings;
    lastSaved = settings;
  }
}

/// A store that always fails, to prove the app copes.
class BrokenSettingsStore implements SettingsStore {
  @override
  Future<AppSettings> read() async => throw StateError('cannot read');

  @override
  Future<void> write(AppSettings settings) async =>
      throw StateError('cannot write');
}
