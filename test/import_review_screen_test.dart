import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loyalty_wallet/card_import_review.dart';
import 'package:loyalty_wallet/import_review_screen.dart';
import 'package:loyalty_wallet/loyalty_card.dart';

LoyaltyCard _card(String store, String number) {
  return LoyaltyCard(storeName: store, memberNumber: number);
}

class _Result {
  bool closed = false;
  ImportReview? review;
}

Future<_Result> _open(WidgetTester tester, ImportReview review) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final result = _Result();

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result.review = await Navigator.push<ImportReview>(
              context,
              MaterialPageRoute(
                builder: (_) => ImportReviewScreen(review: review),
              ),
            );
            result.closed = true;
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();

  return result;
}

ImportReview _review({int skipped = 0}) {
  return buildImportReview(
    existing: [_card('Shop A', '111111'), _card('Shop C', '333333')],
    incoming: [
      _card('Shop B', '222222'),
      _card('Shop A', '444444'),
      _card('Shop C', '333333'),
    ],
    skipped: skipped,
  );
}

void main() {
  testWidgets('shows new cards, same-store cards and cards already held', (
    tester,
  ) async {
    await _open(tester, _review(skipped: 2));

    expect(find.text('New cards'), findsOneWidget);
    expect(find.text('Shop B'), findsOneWidget);
    expect(find.text('Same store, different number'), findsOneWidget);
    expect(find.text('You have: 111111'), findsOneWidget);
    expect(find.text('In the file: 444444'), findsOneWidget);
    expect(find.text('Already in your wallet'), findsOneWidget);
    expect(
      find.text('2 entries in the file were not valid and were left out.'),
      findsOneWidget,
    );
  });

  testWidgets('the button counts only what is chosen', (tester) async {
    await _open(tester, _review());

    expect(find.text('Import 1 card'), findsOneWidget);

    await tester.tap(find.text('Keep both'));
    await tester.pumpAndSettle();

    expect(find.text('Import 2 cards'), findsOneWidget);

    await tester.tap(find.byKey(const Key('import-new-0')));
    await tester.pumpAndSettle();

    expect(find.text('Import 1 card'), findsOneWidget);
  });

  testWidgets('nothing can be imported when nothing is chosen', (tester) async {
    final review = buildImportReview(
      existing: [_card('Shop A', '111111')],
      incoming: [_card('Shop A', '444444')],
    );

    await _open(tester, review);

    expect(find.text('Nothing to import'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('import-confirm')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('Import returns the choices that were made', (tester) async {
    final result = await _open(tester, _review());

    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import-confirm')));
    await tester.pumpAndSettle();

    expect(result.closed, isTrue);
    expect(result.review!.updateCount, 1);
    expect(result.review!.sameStore.single.choice, SameStoreChoice.update);
  });

  testWidgets('Cancel returns nothing', (tester) async {
    final result = await _open(tester, _review());

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(result.closed, isTrue);
    expect(result.review, isNull);
  });

  testWidgets('text from a file is shown as plain text', (tester) async {
    final review = buildImportReview(
      existing: const [],
      incoming: [_card('<b>Bold</b> [link](http://x.test)', '123456')],
    );

    await _open(tester, review);

    expect(find.text('<b>Bold</b> [link](http://x.test)'), findsOneWidget);
  });
}
