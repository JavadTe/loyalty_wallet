import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A file that another app sent to Loyalty Wallet, such as a `.lwallet` file
/// opened from the share sheet. It holds either the file's bytes or a message
/// saying why the file could not be read.
class IncomingFile {
  final List<int>? bytes;
  final String? error;

  const IncomingFile.bytes(List<int> this.bytes) : error = null;

  const IncomingFile.failed(String this.error) : bytes = null;
}

/// Where files sent from outside the app come from.
abstract class IncomingFileSource {
  /// Returns the waiting file once, then null until another one arrives.
  Future<IncomingFile?> take();

  /// Calls [onAvailable] when a file arrives while the app is already open.
  void listen(VoidCallback onAvailable);

  void dispose();
}

/// For platforms that cannot receive files from outside yet.
class NoIncomingFileSource implements IncomingFileSource {
  const NoIncomingFileSource();

  @override
  Future<IncomingFile?> take() async => null;

  @override
  void listen(VoidCallback onAvailable) {}

  @override
  void dispose() {}
}

/// Receives files from the Android side of the app.
///
/// The Android code reads the file, refuses anything over the size limit and
/// hands the bytes over. The app never opens or runs the file.
class ChannelIncomingFileSource implements IncomingFileSource {
  static const channelName = 'io.github.javadte.loyaltywallet/incoming';

  static const tooLargeMessage = 'This file is too large to be a card file.';
  static const unreadableMessage = 'Could not open that file.';

  final MethodChannel _channel;

  ChannelIncomingFileSource({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  @override
  Future<IncomingFile?> take() async {
    final Object? reply;

    try {
      reply = await _channel.invokeMethod<Object?>('takeFile');
    } catch (_) {
      // No receiver on this platform (or in a test): nothing is waiting.
      return null;
    }

    if (reply is! Map) return null;

    final bytes = reply['bytes'];

    if (bytes is Uint8List) return IncomingFile.bytes(bytes);

    return IncomingFile.failed(
      reply['error'] == 'too_large' ? tooLargeMessage : unreadableMessage,
    );
  }

  @override
  void listen(VoidCallback onAvailable) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'fileAvailable') onAvailable();
      return null;
    });
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
  }
}

/// The source for the current platform.
IncomingFileSource defaultIncomingFileSource() {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return ChannelIncomingFileSource();
  }

  return const NoIncomingFileSource();
}
