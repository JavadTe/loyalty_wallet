import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_share.dart';
import 'package:loyalty_wallet/incoming_file.dart';
import 'package:loyalty_wallet/loyalty_card.dart';
import 'package:loyalty_wallet/main.dart';

import 'test_api_credential_store.dart';
import 'test_card_store.dart';
import 'test_settings_store.dart';

/// A stand-in for the Android side: files wait in [queue] until taken.
class FakeIncomingFileSource implements IncomingFileSource {
  final List<IncomingFile> queue;
  VoidCallback? onAvailable;
  int takes = 0;

  FakeIncomingFileSource([List<IncomingFile> files = const []])
    : queue = List<IncomingFile>.of(files);

  @override
  Future<IncomingFile?> take() async {
    takes++;

    return queue.isEmpty ? null : queue.removeAt(0);
  }

  @override
  void listen(VoidCallback onAvailable) => this.onAvailable = onAvailable;

  @override
  void dispose() {}
}

Future<List<int>> _cardFile() {
  return CardShareCodec.encode(
    [LoyaltyCard(storeName: 'Flybuys', memberNumber: '123456')],
    'a long passphrase',
    iterations: 10000,
    useIsolate: false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('looksLikeCardFile', () {
    test('accepts a card file without a passphrase', () async {
      expect(CardShareCodec.looksLikeCardFile(await _cardFile()), isTrue);
    });

    test('refuses an empty file', () {
      expect(CardShareCodec.looksLikeCardFile(const []), isFalse);
    });

    test('refuses plain text', () {
      expect(CardShareCodec.looksLikeCardFile(utf8.encode('hello')), isFalse);
    });

    test('refuses bytes that are not text', () {
      expect(CardShareCodec.looksLikeCardFile([0xff, 0xfe, 0x00]), isFalse);
    });

    test('refuses JSON from another format', () {
      expect(
        CardShareCodec.looksLikeCardFile(utf8.encode('{"format":"other"}')),
        isFalse,
      );
      expect(CardShareCodec.looksLikeCardFile(utf8.encode('[1,2]')), isFalse);
    });

    test('refuses a file over the size limit', () {
      final big = List<int>.filled(CardShareCodec.maxFileBytes + 1, 32);

      expect(CardShareCodec.looksLikeCardFile(big), isFalse);
    });
  });

  group('ChannelIncomingFileSource', () {
    const channel = MethodChannel(ChannelIncomingFileSource.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    void reply(Future<Object?> Function(MethodCall call) handler) {
      messenger.setMockMethodCallHandler(channel, handler);
    }

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('returns the bytes of a waiting file', () async {
      reply((call) async {
        expect(call.method, 'takeFile');

        return {
          'bytes': Uint8List.fromList([1, 2, 3]),
        };
      });

      final file = await ChannelIncomingFileSource().take();

      expect(file!.bytes, [1, 2, 3]);
      expect(file.error, isNull);
    });

    test('returns null when nothing is waiting', () async {
      reply((call) async => null);

      expect(await ChannelIncomingFileSource().take(), isNull);
    });

    test('says when the file was too large', () async {
      reply((call) async => {'error': 'too_large'});

      final file = await ChannelIncomingFileSource().take();

      expect(file!.bytes, isNull);
      expect(file.error, ChannelIncomingFileSource.tooLargeMessage);
    });

    test('says when the file could not be read', () async {
      reply((call) async => {'error': 'unreadable'});

      final file = await ChannelIncomingFileSource().take();

      expect(file!.error, ChannelIncomingFileSource.unreadableMessage);
    });

    test('treats a channel failure as nothing waiting', () async {
      reply((call) async => throw PlatformException(code: 'broken'));

      expect(await ChannelIncomingFileSource().take(), isNull);
    });

    test('treats a missing receiver as nothing waiting', () async {
      expect(await ChannelIncomingFileSource().take(), isNull);
    });

    test('tells the app when a file arrives while it is open', () async {
      final source = ChannelIncomingFileSource();
      var calls = 0;

      source.listen(() => calls++);

      await messenger.handlePlatformMessage(
        ChannelIncomingFileSource.channelName,
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('fileAvailable'),
        ),
        (_) {},
      );

      expect(calls, 1);

      source.dispose();
    });
  });

  group('in the app', () {
    Future<MemoryCardStore> open(
      WidgetTester tester,
      FakeIncomingFileSource incoming,
    ) async {
      final store = MemoryCardStore();

      await tester.pumpWidget(
        LoyaltyWalletApp(
          cardStore: store,
          apiCredentialStore: MemoryApiCredentialStore(),
          settingsStore: MemorySettingsStore(),
          incomingFiles: incoming,
        ),
      );
      await tester.pumpAndSettle();

      return store;
    }

    testWidgets('a file that is not a card file is refused at once', (
      tester,
    ) async {
      final incoming = FakeIncomingFileSource([
        IncomingFile.bytes(utf8.encode('hello')),
      ]);
      final store = await open(tester, incoming);

      expect(find.text('This is not a Loyalty Wallet card file.'), findsOne);
      expect(find.byType(AlertDialog), findsNothing);
      expect(store.cards, isEmpty);
    });

    testWidgets('a problem reading the file is shown', (tester) async {
      final incoming = FakeIncomingFileSource([
        const IncomingFile.failed('This file is too large to be a card file.'),
      ]);

      await open(tester, incoming);

      expect(find.text('This file is too large to be a card file.'), findsOne);
    });

    testWidgets('a card file at start-up asks for the passphrase', (
      tester,
    ) async {
      final bytes = (await tester.runAsync(_cardFile))!;
      final incoming = FakeIncomingFileSource([IncomingFile.bytes(bytes)]);
      final store = await open(tester, incoming);

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(store.cards, isEmpty);
    });

    testWidgets('a file that arrives while the app is open is handled', (
      tester,
    ) async {
      final incoming = FakeIncomingFileSource();
      await open(tester, incoming);

      expect(
        find.text('This is not a Loyalty Wallet card file.'),
        findsNothing,
      );

      incoming.queue.add(IncomingFile.bytes(utf8.encode('not cards')));
      incoming.onAvailable!();
      await tester.pumpAndSettle();

      expect(find.text('This is not a Loyalty Wallet card file.'), findsOne);
    });

    testWidgets('a second file waits until the first has been dealt with', (
      tester,
    ) async {
      final bytes = (await tester.runAsync(_cardFile))!;
      final incoming = FakeIncomingFileSource([IncomingFile.bytes(bytes)]);
      await open(tester, incoming);

      // The passphrase dialog for the first file is open.
      expect(find.byType(AlertDialog), findsOneWidget);

      incoming.queue.add(IncomingFile.bytes(utf8.encode('second')));
      incoming.onAvailable!();
      await tester.pump();

      expect(
        find.text('This is not a Loyalty Wallet card file.'),
        findsNothing,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('This is not a Loyalty Wallet card file.'), findsOne);
    });
  });
}
