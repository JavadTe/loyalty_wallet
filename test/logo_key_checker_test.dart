import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/logo_key_checker.dart';

void main() {
  late HttpServer server;
  late Uri lastRequest;
  var status = 200;
  var neverAnswer = false;

  Future<LogoKeyChecker> checkerFor({Duration? timeout}) async {
    return LogoDevKeyChecker(
      scheme: 'http',
      host: InternetAddress.loopbackIPv4.address,
      port: server.port,
      timeout: timeout ?? const Duration(seconds: 5),
    );
  }

  setUp(() async {
    status = 200;
    neverAnswer = false;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      lastRequest = request.uri;
      if (neverAnswer) return;
      request.response.statusCode = status;
      request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test(
    'a 200 answer means the key works, and the key is sent as a token',
    () async {
      final checker = await checkerFor();

      expect(await checker.check('pk_test_value'), KeyCheckResult.works);
      expect(lastRequest.queryParameters['token'], 'pk_test_value');
    },
  );

  test('a 202 answer also means the key works', () async {
    status = 202;
    expect(await (await checkerFor()).check('pk_x'), KeyCheckResult.works);
  });

  test('401 and 403 mean the key is rejected', () async {
    status = 401;
    expect(await (await checkerFor()).check('pk_x'), KeyCheckResult.rejected);
    status = 403;
    expect(await (await checkerFor()).check('pk_x'), KeyCheckResult.rejected);
  });

  test('429 means too many requests', () async {
    status = 429;
    expect(
      await (await checkerFor()).check('pk_x'),
      KeyCheckResult.rateLimited,
    );
  });

  test('other answers are reported as unexpected', () async {
    status = 500;
    expect(await (await checkerFor()).check('pk_x'), KeyCheckResult.unexpected);
  });

  test('gives up when nothing answers in time', () async {
    neverAnswer = true;
    final checker = await checkerFor(
      timeout: const Duration(milliseconds: 300),
    );

    expect(await checker.check('pk_x'), KeyCheckResult.unreachable);
  });

  test('reports unreachable when nothing is listening', () async {
    final port = server.port;
    await server.close(force: true);
    final checker = LogoDevKeyChecker(
      scheme: 'http',
      host: InternetAddress.loopbackIPv4.address,
      port: port,
      timeout: const Duration(seconds: 2),
    );

    expect(await checker.check('pk_x'), KeyCheckResult.unreachable);

    // tearDown closes the server again, which is harmless.
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  });

  test('asks for one well-known logo without a fallback image', () async {
    await (await checkerFor()).check('pk_test_value');

    expect(lastRequest.path, '/stripe.com');
    expect(lastRequest.queryParameters['fallback'], '404');
    expect(lastRequest.queryParameters['format'], 'png');
    expect(lastRequest.queryParameters['size'], '32');
  });

  test(
    'the key is only sent as the token, never as part of the path',
    () async {
      await (await checkerFor()).check('pk_test_value');

      expect(lastRequest.path.contains('pk_test_value'), isFalse);
    },
  );
}
