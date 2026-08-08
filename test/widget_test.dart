import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:the_multitool/shell/dashboard/dashboard_screen.dart';
import 'package:the_multitool/subapps/registry.dart';

void main() {
  test('registry entries are well-formed', () {
    expect(subApps, isNotEmpty);
    final ids = subApps.map((a) => a.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'sub-app ids must be unique');
    for (final app in subApps) {
      expect(app.id, isNotEmpty);
      expect(app.name, isNotEmpty);
      expect(
        app.routes,
        isNotEmpty,
        reason: '${app.id} must serve /apps/${app.id}',
      );
    }
  });

  testWidgets('dashboard renders a tile per registered sub-app',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: DashboardScreen())),
    );
    for (final app in subApps) {
      expect(find.text(app.name), findsOneWidget);
    }
  });
}
