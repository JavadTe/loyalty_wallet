import 'package:material_ui/material_ui.dart';
import 'package:local_auth/local_auth.dart';

/// Checks that the person holding the phone is its owner, using the phone's
/// own fingerprint, face unlock or screen lock (PIN, pattern or password).
/// The app never sees or stores a fingerprint, a face or a PIN. Tests pass a
/// fake one.
abstract class AppAuthenticator {
  /// False when the phone has no screen lock or biometric set up.
  Future<bool> isSupported();

  /// Asks the phone to check the person. True only if they passed.
  Future<bool> authenticate(String reason);
}

class LocalAuthAuthenticator implements AppAuthenticator {
  LocalAuthentication? _auth;

  LocalAuthentication get _plugin => _auth ??= LocalAuthentication();

  @override
  Future<bool> isSupported() async {
    try {
      return await _plugin.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _plugin.authenticate(localizedReason: reason);
    } catch (_) {
      // Cancelled, too many tries, or no lock set up: not unlocked.
      return false;
    }
  }
}

/// How long the app can be out of sight before it locks again. It covers
/// things like the camera, the file picker and the share sheet, which leave
/// the app for a moment.
const appLockGrace = Duration(seconds: 30);

/// Covers the whole app with a lock screen while the lock is on and the
/// person has not been checked. The wallet underneath stays hidden and cannot
/// be tapped.
class AppLockGate extends StatefulWidget {
  /// Whether the lock is turned on in Settings.
  final bool enabled;

  /// False until the saved settings have been read. Until then the app is
  /// covered, so cards never show for a moment before a lock is known.
  final bool ready;
  final AppAuthenticator authenticator;
  final Duration grace;

  /// The time now. Tests pass their own clock.
  final DateTime Function() now;
  final Widget child;

  const AppLockGate({
    super.key,
    required this.enabled,
    this.ready = true,
    required this.authenticator,
    required this.child,
    this.grace = appLockGrace,
    this.now = DateTime.now,
  });

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool locked = false;
  bool decided = false;
  bool checking = false;
  DateTime? leftAt;
  String? message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    decideStart();
  }

  /// Once the settings are known, start locked if the lock is on.
  void decideStart() {
    if (decided || !widget.ready) return;

    decided = true;
    locked = widget.enabled;

    if (locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unlock();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(AppLockGate oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!decided && widget.ready) {
      setState(decideStart);
      return;
    }

    // Turning the lock off opens the app. Turning it on does not lock the
    // person out of the screen they are using: Settings has just checked them.
    if (!widget.enabled && locked) {
      setState(() {
        locked = false;
        message = null;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      leftAt ??= widget.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = leftAt;

      leftAt = null;

      if (widget.enabled &&
          !checking &&
          !locked &&
          left != null &&
          widget.now().difference(left) >= widget.grace) {
        setState(() => locked = true);
        unlock();
      }
    }
  }

  Future<void> unlock() async {
    if (checking) return;

    checking = true;

    if (mounted) setState(() => message = null);

    var passed = false;

    // A phone with no screen lock has nothing to check against, and anyone
    // can open it anyway. Do not lock the owner out of their own wallet.
    if (!await widget.authenticator.isSupported()) {
      passed = true;
    } else {
      passed = await widget.authenticator.authenticate('Unlock Loyalty Wallet');
    }

    checking = false;
    leftAt = null;

    if (!mounted) return;

    setState(() {
      if (passed) {
        locked = false;
      } else {
        message = 'Could not unlock. Try again.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IgnorePointer(
          ignoring: locked,
          child: ExcludeSemantics(excluding: locked, child: widget.child),
        ),
        if (!widget.ready)
          Positioned.fill(
            // Only a visual cover: it never blocks taps, so the app still
            // works if the saved settings are slow to load.
            child: IgnorePointer(
              child: ColoredBox(
                key: const Key('settings-loading-cover'),
                color: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          ),
        if (locked)
          Positioned.fill(
            child: _LockScreen(message: message, onUnlock: unlock),
          ),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  final String? message;
  final VoidCallback onUnlock;

  const _LockScreen({required this.message, required this.onUnlock});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      key: const Key('lock-screen'),
      color: theme.scaffoldBackgroundColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 64, color: theme.hintColor),
              const SizedBox(height: 16),
              Text(
                'Loyalty Wallet is locked',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message!, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('unlock-button'),
                onPressed: onUnlock,
                icon: const Icon(Icons.lock_open),
                label: const Text('Unlock'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
