import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/theme/grocery_widgets.dart';

/// Opens the prompt and hands back a holder for its future, so a test can
/// assert on what the dialog does *while* the search is in flight and still
/// read the eventual result.
class _Opened {
  Future<BarcodePromptOutcome<String>?>? future;
}

Future<_Opened> _open(
  WidgetTester tester, {
  required Future<String?> Function(String) onSearch,
}) async {
  final opened = _Opened();

  await tester.pumpWidget(
    CupertinoApp(
      home: Builder(
        builder: (context) => CupertinoButton(
          onPressed: () {
            opened.future = GroceryBarcodePromptSheet.show<String>(
              context,
              onSearch: onSearch,
            );
          },
          child: const Text('open'),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return opened;
}

Future<void> _type(WidgetTester tester, String value) async {
  await tester.enterText(find.byType(CupertinoTextField), value);
  // The confirm action is relabelled "Search again" once a search has missed.
  final retry = find.text('Search again');
  await tester.tap(retry.evaluate().isEmpty ? find.text('Search') : retry);
}

void main() {
  group('GroceryBarcodePromptSheet', () {
    testWidgets('stays open with a spinner while searching', (tester) async {
      // The bug this guards: the dialog used to pop on Search and leave the
      // user staring at a blank screen for the ~1s a three-database lookup
      // can take.
      final gate = Completer<String?>();
      final opened = await _open(tester, onSearch: (_) => gate.future);

      await _type(tester, '4800016641503');
      await tester.pump();

      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(find.text('Searching…'), findsOneWidget);
      // Crucially, the dialog is still on screen.
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);

      gate.complete('found');
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect((await opened.future as BarcodePromptFound).result, 'found');
    });

    testWidgets('Search is disabled while a lookup is in flight',
        (tester) async {
      var calls = 0;
      final gate = Completer<String?>();
      await _open(tester, onSearch: (_) {
        calls++;
        return gate.future;
      });

      await _type(tester, '123');
      await tester.pump();

      // Tapping again must not fire a second request.
      await tester.tap(find.text('Search'));
      await tester.pump();
      expect(calls, 1);

      gate.complete('x');
      await tester.pumpAndSettle();
    });

    testWidgets('a miss keeps the dialog open with a message', (tester) async {
      // Lets the user fix a typo without starting the whole flow again.
      await _open(tester, onSearch: (_) async => null);

      await _type(tester, '0000000000000');
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.textContaining('No match found'), findsOneWidget);
      expect(find.byType(CupertinoActivityIndicator), findsNothing);
    });

    testWidgets('retrying after a miss clears the message', (tester) async {
      var attempt = 0;
      final opened = await _open(tester, onSearch: (_) async {
        attempt++;
        return attempt == 1 ? null : 'found';
      });

      await _type(tester, 'bad');
      await tester.pumpAndSettle();
      expect(find.textContaining('No match found'), findsOneWidget);

      await _type(tester, 'good');
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoAlertDialog), findsNothing);
      expect((await opened.future as BarcodePromptFound).result, 'found');
    });

    testWidgets('a thrown lookup surfaces an error, not a crash',
        (tester) async {
      await _open(tester, onSearch: (_) async => throw Exception('offline'));

      await _type(tester, '123');
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.textContaining('Lookup failed'), findsOneWidget);
    });

    testWidgets('no Add-manually button until something actually misses',
        (tester) async {
      await _open(tester, onSearch: (_) async => 'found');

      expect(find.text('Add manually'), findsNothing);
    });

    testWidgets('a miss offers an explicit Add-manually button',
        (tester) async {
      await _open(tester, onSearch: (_) async => null);

      await _type(tester, '0000000000000');
      await tester.pumpAndSettle();

      expect(find.text('Add manually'), findsOneWidget);
      // The confirm action becomes a retry rather than a first search.
      expect(find.text('Search again'), findsOneWidget);
    });

    testWidgets('Add manually returns the typed barcode, not null',
        (tester) async {
      // The barcode must survive so the new product carries it and the next
      // scan is a catalog hit.
      final opened = await _open(tester, onSearch: (_) async => null);

      await _type(tester, '4800016641503');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add manually'));
      await tester.pumpAndSettle();

      final outcome = await opened.future;
      expect(outcome, isA<BarcodePromptAddManually<String>>());
      expect(
        (outcome as BarcodePromptAddManually).barcode,
        '4800016641503',
      );
    });

    testWidgets('a failed lookup offers retry, not Add manually',
        (tester) async {
      // The product may well exist — the network failed, so pushing the user
      // toward manual entry would be wrong.
      await _open(tester, onSearch: (_) async => throw Exception('offline'));

      await _type(tester, '123');
      await tester.pumpAndSettle();

      expect(find.text('Add manually'), findsNothing);
    });

    testWidgets('cancel resolves to null even after a miss', (tester) async {
      // Cancel must always mean "do nothing" — never a back door into the
      // manual-entry form.
      final opened = await _open(tester, onSearch: (_) async => null);

      await _type(tester, '999');
      await tester.pumpAndSettle();
      expect(find.text('Add manually'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(await opened.future, isNull);
    });

    testWidgets('an empty field does not trigger a search', (tester) async {
      var calls = 0;
      await _open(tester, onSearch: (_) async {
        calls++;
        return 'x';
      });

      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();

      expect(calls, 0);
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    });
  });
}
