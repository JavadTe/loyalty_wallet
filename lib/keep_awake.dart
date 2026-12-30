import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on, and lets it sleep again. Tests use a fake version.
abstract interface class ScreenKeeper {
  Future<void> keepOn();

  Future<void> release();
}

/// Uses the phone's own "keep screen on" setting through wakelock_plus.
///
/// If the phone cannot do this, the problem is ignored: the card still opens
/// and the screen just sleeps as normal.
class WakelockScreenKeeper implements ScreenKeeper {
  const WakelockScreenKeeper();

  @override
  Future<void> keepOn() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
  }

  @override
  Future<void> release() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }
}
