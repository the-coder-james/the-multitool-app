import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:the_multitool/subapps/grocery/screens/tools_screen.dart';

/// Drives the Tools calculator through its real widget, since the parsing
/// lives in a private state class.
Future<void> _pumpTools(WidgetTester tester) async {
  await tester.pumpWidget(
    const ProviderScope(
      child: MaterialApp(home: ToolsScreen()),
    ),
  );
  await tester.pump();
}

Future<void> _addAmount(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('grocery_text_field_Add amount')), text);
  await tester.tap(find.widgetWithText(CupertinoButton, 'Add').first);
  await tester.pump();
}

void main() {
  testWidgets('adds plain amounts into a running total', (tester) async {
    await _pumpTools(tester);

    await _addAmount(tester, '49.75');
    expect(find.text('49.75'), findsWidgets);

    await _addAmount(tester, '10.25');
    // 49.75 + 10.25 = 60.00
    expect(find.text('60.00'), findsOneWidget);
  });

  testWidgets('expands 3x25 quantity shorthand', (tester) async {
    await _pumpTools(tester);

    await _addAmount(tester, '3x25');
    // Appears twice: once as the running total, once as the tape entry.
    expect(find.text('75.00'), findsNWidgets(2));
  });

  testWidgets('rejects nonsense without changing the total', (tester) async {
    await _pumpTools(tester);

    await _addAmount(tester, 'abc');
    expect(find.textContaining('Enter a number'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);
  });

  testWidgets('removing an entry updates the total', (tester) async {
    await _pumpTools(tester);

    await _addAmount(tester, '100');
    await _addAmount(tester, '50');
    expect(find.text('150.00'), findsOneWidget);

    // Remove the first entry.
    await tester.tap(find.byIcon(CupertinoIcons.minus_circle).first);
    await tester.pump();
    expect(find.text('50.00'), findsWidgets);
  });

  testWidgets('rejects scientific notation', (tester) async {
    // The dangerous one: double.tryParse('1e3') is 1000.0, so a typo for "1"
    // silently added ₱1,000 and the tape rendered it as a plain 1000.00 with
    // nothing to suggest anything was wrong.
    await _pumpTools(tester);

    await _addAmount(tester, '1e3');
    expect(find.textContaining('Enter a number'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);
    expect(find.text('1000.00'), findsNothing);
  });

  testWidgets('rejects negative amounts', (tester) async {
    // This is a sum of shelf prices, not a ledger — a negative entry
    // quietly subtracted from the basket total.
    await _pumpTools(tester);

    await _addAmount(tester, '100');
    expect(find.text('100.00'), findsWidgets);

    await _addAmount(tester, '-5');
    expect(find.textContaining('Enter a number'), findsOneWidget);
    // Total unchanged: the rejected entry never reached it.
    expect(find.text('100.00'), findsWidgets);
    expect(find.text('95.00'), findsNothing);
  });

  testWidgets('rejects a negative inside quantity shorthand', (tester) async {
    await _pumpTools(tester);

    await _addAmount(tester, '3x-25');
    expect(find.textContaining('Enter a number'), findsOneWidget);
    expect(find.text('0.00'), findsOneWidget);
  });

  testWidgets('still accepts a plain zero', (tester) async {
    // Zero is not negative — a free item is a legitimate basket entry.
    await _pumpTools(tester);

    await _addAmount(tester, '0');
    expect(find.textContaining('Enter a number'), findsNothing);
  });
}
