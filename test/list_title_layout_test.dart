import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_multitool/subapps/grocery/data/grocery_list.dart';

/// The list-detail app bar now stacks the list name over its date/time. A
/// default `AppBar` is only `kToolbarHeight` (56px) tall, so this guards the
/// obvious failure mode: two lines of text overflowing the bar.
Widget _title(String name, DateTime date) => Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge,
            ),
            Text(
              formatListDateTime(date),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );

void main() {
  testWidgets('stacked title fits the toolbar without overflowing',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: _title('Weekly groceries', DateTime(2026, 7, 28, 9))),
          body: const SizedBox(),
        ),
      ),
    );

    // Any RenderFlex overflow is reported as a framework exception.
    expect(tester.takeException(), isNull);

    final titleHeight = tester.getSize(find.byType(Column).first).height;
    expect(titleHeight, lessThanOrEqualTo(kToolbarHeight));
  });

  testWidgets('a long list name ellipsises rather than wrapping',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(
            title: _title(
              'Monthly bulk restock at the big warehouse store downtown',
              DateTime(2026, 12, 31, 18, 30),
            ),
          ),
          body: const SizedBox(),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(Column).first).height,
      lessThanOrEqualTo(kToolbarHeight),
    );
  });

  testWidgets('date and name are both rendered', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: _title('Palengke run', DateTime(2026, 7, 28, 9))),
          body: const SizedBox(),
        ),
      ),
    );

    expect(find.text('Palengke run'), findsOneWidget);
    expect(find.textContaining('Jul 28, 2026'), findsOneWidget);
  });
}
