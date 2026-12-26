import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bluewallet_np/providers/theme_provider.dart';
import 'package:bluewallet_np/screens/dashboard_screen.dart';
import 'package:bluewallet_np/services/dashboard_service.dart';

Widget dashboard(Future<DashboardData> Function() load) =>
    ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(home: DashboardScreen(loadData: load)));

void main() {
  testWidgets(
      'Initial failure shows retry and recovers without late initialization error',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(dashboard(() async {
      if (++calls == 1) throw StateError('storage unavailable');
      return parseDashboardRecords({});
    }));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(calls, 2);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Refresh preserves content, coalesces requests and survives disposal',
      (tester) async {
    final pending = Completer<DashboardData>();
    var calls = 0;
    await tester.pumpWidget(dashboard(() {
      calls++;
      return calls == 1
          ? Future.value(parseDashboardRecords({}))
          : pending.future;
    }));
    await tester.pumpAndSettle();
    final refresh =
        tester.widget<RefreshIndicator>(find.byType(RefreshIndicator));
    final first = refresh.onRefresh();
    final second = refresh.onRefresh();
    await tester.pump();
    expect(calls, 2);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    pending.complete(parseDashboardRecords({}));
    await Future.wait([first, second]);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Refresh failure keeps the last successful dashboard',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(dashboard(() async {
      if (++calls > 1) throw StateError('refresh failed');
      return parseDashboardRecords({});
    }));
    await tester.pumpAndSettle();
    await tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pump();
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
