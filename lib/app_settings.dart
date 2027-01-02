import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How big the text is, on top of the phone's own text size setting.
enum TextSize {
  small(0.9, 'Small'),
  normal(1.0, 'Default'),
  large(1.15, 'Large'),
  largest(1.3, 'Largest');

  /// What the text size is multiplied by.
  final double factor;

  /// The name shown in Settings.
  final String label;

  const TextSize(this.factor, this.label);
}

/// The smallest and largest text scale the app will use, whatever the phone
/// and the person's choice add up to. The top limit stops text from growing so
/// much that cards and grids break.
const minTextScale = 0.8;
const maxTextScale = 1.6;

/// The text scale to use: the phone's own text scale times the person's
/// choice, kept between [minTextScale] and [maxTextScale].
double effectiveTextScale({
  required double systemScale,
  required TextSize size,
}) {
  return (systemScale * size.factor)
      .clamp(minTextScale, maxTextScale)
      .toDouble();
}

/// The choices a person can make on the Settings screen.
class AppSettings {
  /// Turn the screen up to full brightness while a card is open.
  final bool fullBrightness;

  /// Stop the screen from locking while a card is open.
  final bool keepScreenAwake;

  /// Follow the phone, or always use light or dark mode.
  final ThemeMode themeMode;

  /// How big the text is. Changes apply straight away.
  final TextSize textSize;

  /// When the cards were last saved to a backup file, if ever.
  final DateTime? lastBackup;

  /// The IDs of the cards pinned to the top of the home screen. This stays on
  /// this phone: a shared or backed-up file does not carry it.
  final List<String> favouriteCardIds;

  /// Ask for the phone's fingerprint, face or screen lock before showing
  /// cards. Off until the person turns it on.
  final bool appLock;

  /// Show a reminder on the home screen when a backup is due.
  final bool backupReminder;

  /// "Remind me later" hides the reminder until this time.
  final DateTime? reminderSnoozedUntil;

  const AppSettings({
    this.fullBrightness = true,
    this.keepScreenAwake = true,
    this.themeMode = ThemeMode.system,
    this.textSize = TextSize.normal,
    this.lastBackup,
    this.favouriteCardIds = const [],
    this.appLock = false,
    this.backupReminder = true,
    this.reminderSnoozedUntil,
  });

  AppSettings copyWith({
    bool? fullBrightness,
    bool? keepScreenAwake,
    ThemeMode? themeMode,
    TextSize? textSize,
    DateTime? lastBackup,
    List<String>? favouriteCardIds,
    bool? appLock,
    bool? backupReminder,
    DateTime? reminderSnoozedUntil,
  }) {
    return AppSettings(
      fullBrightness: fullBrightness ?? this.fullBrightness,
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      themeMode: themeMode ?? this.themeMode,
      textSize: textSize ?? this.textSize,
      lastBackup: lastBackup ?? this.lastBackup,
      favouriteCardIds: favouriteCardIds ?? this.favouriteCardIds,
      appLock: appLock ?? this.appLock,
      backupReminder: backupReminder ?? this.backupReminder,
      reminderSnoozedUntil: reminderSnoozedUntil ?? this.reminderSnoozedUntil,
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
  static const textSizeKey = 'settings_text_size';
  static const lastBackupKey = 'settings_last_backup';
  static const favouriteCardsKey = 'settings_favourite_cards';
  static const appLockKey = 'settings_app_lock';
  static const backupReminderKey = 'settings_backup_reminder';
  static const reminderSnoozedKey = 'settings_reminder_snoozed_until';

  @override
  Future<AppSettings> read() async {
    final preferences = await SharedPreferences.getInstance();

    return AppSettings(
      fullBrightness: preferences.getBool(fullBrightnessKey) ?? true,
      keepScreenAwake: preferences.getBool(keepScreenAwakeKey) ?? true,
      themeMode: _themeModeFrom(preferences.getString(themeModeKey)),
      textSize: _textSizeFrom(preferences.getString(textSizeKey)),
      lastBackup: DateTime.tryParse(preferences.getString(lastBackupKey) ?? ''),
      favouriteCardIds:
          preferences.getStringList(favouriteCardsKey) ?? const [],
      appLock: preferences.getBool(appLockKey) ?? false,
      backupReminder: preferences.getBool(backupReminderKey) ?? true,
      reminderSnoozedUntil: DateTime.tryParse(
        preferences.getString(reminderSnoozedKey) ?? '',
      ),
    );
  }

  @override
  Future<void> write(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();

    await preferences.setBool(fullBrightnessKey, settings.fullBrightness);
    await preferences.setBool(keepScreenAwakeKey, settings.keepScreenAwake);
    await preferences.setString(themeModeKey, settings.themeMode.name);
    await preferences.setString(textSizeKey, settings.textSize.name);

    await preferences.setStringList(
      favouriteCardsKey,
      settings.favouriteCardIds,
    );
    await preferences.setBool(appLockKey, settings.appLock);
    await preferences.setBool(backupReminderKey, settings.backupReminder);

    final snoozedUntil = settings.reminderSnoozedUntil;

    if (snoozedUntil == null) {
      await preferences.remove(reminderSnoozedKey);
    } else {
      await preferences.setString(
        reminderSnoozedKey,
        snoozedUntil.toIso8601String(),
      );
    }

    final lastBackup = settings.lastBackup;

    if (lastBackup == null) {
      await preferences.remove(lastBackupKey);
    } else {
      await preferences.setString(lastBackupKey, lastBackup.toIso8601String());
    }
  }

  static TextSize _textSizeFrom(String? name) {
    for (final size in TextSize.values) {
      if (size.name == name) return size;
    }

    return TextSize.normal;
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
  bool _loaded = false;

  SettingsController(this._store);

  AppSettings get settings => _settings;

  /// False until the saved settings have been read (or could not be read), so
  /// the app does not show cards for a moment before an app lock is known.
  bool get loaded => _loaded;

  Future<void> load() async {
    try {
      _settings = await _store.read();
    } catch (_) {
      // Keep the defaults.
    }

    _loaded = true;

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
