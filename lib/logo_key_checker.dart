import 'dart:async';
import 'dart:io';

/// What happened when a logo.dev key was tried.
enum KeyCheckResult {
  /// logo.dev accepted the key.
  works,

  /// logo.dev said the key is missing or not valid.
  rejected,

  /// logo.dev said too many requests were made.
  rateLimited,

  /// No answer: no internet, or it took too long.
  unreachable,

  /// logo.dev answered, but not in a way that tells us if the key works.
  unexpected,
}

abstract interface class LogoKeyChecker {
  Future<KeyCheckResult> check(String key);
}

/// Checks a key by asking logo.dev for one well-known logo.
///
/// The key is only sent to logo.dev, over HTTPS, and is never logged. The wait
/// is limited by [timeout] so the app never waits forever.
class LogoDevKeyChecker implements LogoKeyChecker {
  final String scheme;
  final String host;
  final int? port;
  final Duration timeout;

  const LogoDevKeyChecker({
    this.scheme = 'https',
    this.host = 'img.logo.dev',
    this.port,
    this.timeout = const Duration(seconds: 10),
  });

  @override
  Future<KeyCheckResult> check(String key) async {
    final uri = Uri(
      scheme: scheme,
      host: host,
      port: port,
      path: '/stripe.com',
      queryParameters: {
        'token': key,
        'size': '32',
        'format': 'png',
        'fallback': '404',
      },
    );

    final client = HttpClient()..connectionTimeout = timeout;

    try {
      return await _ask(client, uri).timeout(timeout);
    } on TimeoutException {
      return KeyCheckResult.unreachable;
    } catch (_) {
      // No connection, a failed secure connection, and so on.
      return KeyCheckResult.unreachable;
    } finally {
      client.close(force: true);
    }
  }

  Future<KeyCheckResult> _ask(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri);
    final response = await request.close();
    await response.drain<void>();

    switch (response.statusCode) {
      case 200:
      case 202:
        return KeyCheckResult.works;
      case 401:
      case 403:
        return KeyCheckResult.rejected;
      case 429:
        return KeyCheckResult.rateLimited;
      default:
        return KeyCheckResult.unexpected;
    }
  }
}
