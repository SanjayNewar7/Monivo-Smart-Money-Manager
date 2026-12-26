import 'package:bluewallet_np/providers/theme_provider.dart';
import 'package:bluewallet_np/widgets/main_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Main navigation bar stays mounted across tab changes',
      (tester) async {
    var index = 0;
    late StateSetter update;
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: MaterialApp(
        home: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return MainLayout(
            currentIndex: index,
            onTabSelected: (next) => update(() => index = next),
            child: MainLayout(
              currentIndex: index,
              child: Scaffold(body: Center(child: Text('Page $index'))),
            ),
          );
        }),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Transactions'), findsOneWidget);
    final barElement = tester.element(find.text('Transactions'));
    await tester.tap(find.text('Transactions'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1'), findsOneWidget);
    expect(tester.element(find.text('Transactions')), same(barElement));
    await tester.tap(find.text('Analytics'));
    await tester.pumpAndSettle();
    expect(find.text('Page 2'), findsOneWidget);
    expect(tester.element(find.text('Transactions')), same(barElement));
  });
}
