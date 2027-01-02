import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/app_palette.dart';
import 'package:loyalty_wallet/card_detail_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

void main() {
  test('light mode keeps the colours the app always used', () {
    expect(AppPalette.light.page, const Color(0xFFF7F7FA));
    expect(AppPalette.light.surface, Colors.white);
    expect(AppPalette.light.searchFill, const Color(0xFFECEEF2));
    expect(AppPalette.light.mutedText, Colors.black54);
  });

  test('dark mode uses a dark page with light text', () {
    final dark = AppPalette.dark;

    expect(ThemeData.estimateBrightnessForColor(dark.page), Brightness.dark);
    expect(ThemeData.estimateBrightnessForColor(dark.surface), Brightness.dark);
    expect(ThemeData.estimateBrightnessForColor(dark.text), Brightness.light);
    expect(
      ThemeData.estimateBrightnessForColor(dark.mutedText),
      Brightness.light,
    );
  });

  test('every dark colour differs from its light colour', () {
    expect(AppPalette.dark.page, isNot(AppPalette.light.page));
    expect(AppPalette.dark.surface, isNot(AppPalette.light.surface));
    expect(AppPalette.dark.text, isNot(AppPalette.light.text));
    expect(
      AppPalette.dark.noticeBackground,
      isNot(AppPalette.light.noticeBackground),
    );
    expect(
      AppPalette.dark.noteBackground,
      isNot(AppPalette.light.noteBackground),
    );
    expect(
      AppPalette.dark.infoBackground,
      isNot(AppPalette.light.infoBackground),
    );
  });

  group('dark mode contrast', () {
    double ratio(Color a, Color b) {
      final x = a.computeLuminance();
      final y = b.computeLuminance();
      final hi = x > y ? x : y;
      final lo = x > y ? y : x;

      return (hi + 0.05) / (lo + 0.05);
    }

    final dark = AppPalette.dark;

    test('main and muted text are easy to read on every panel', () {
      for (final background in [dark.page, dark.surface, dark.searchFill]) {
        expect(ratio(dark.text, background), greaterThanOrEqualTo(4.5));
        expect(ratio(dark.strongText, background), greaterThanOrEqualTo(4.5));
        expect(ratio(dark.mutedText, background), greaterThanOrEqualTo(4.5));
        expect(ratio(dark.faintText, background), greaterThanOrEqualTo(3));
      }
    });

    test('messages are easy to read on their backgrounds', () {
      expect(
        ratio(dark.noticeText, dark.noticeBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(dark.noteAccent, dark.noteBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(dark.infoText, dark.infoBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(dark.successAccent, dark.successBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        ratio(dark.errorAccent, dark.errorBackground),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('light text on a light panel still reads well', () {
      expect(
        ratio(AppPalette.light.text, AppPalette.light.surface),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  test('the theme uses the page colour for each mode', () {
    expect(
      buildAppTheme(Brightness.light).scaffoldBackgroundColor,
      AppPalette.light.page,
    );
    expect(
      buildAppTheme(Brightness.dark).scaffoldBackgroundColor,
      AppPalette.dark.page,
    );
  });

  testWidgets('the palette follows the current theme', (tester) async {
    late AppPalette found;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.dark),
        home: Builder(
          builder: (context) {
            found = AppPalette.of(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(found, same(AppPalette.dark));
  });

  testWidgets('a card with notes can be shown in dark mode', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.dark,
        home: CardDetailScreen(
          card: LoyaltyCard(
            storeName: 'Flybuys',
            memberNumber: '123456',
            notes: 'Show this at the till.',
          ),
          onCardChanged: (previous, updated) async => null,
          onDelete: (card) async => null,
          fullBrightness: false,
          keepAwake: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Show this at the till.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
