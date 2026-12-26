import 'package:bluewallet_np/providers/theme_provider.dart';
import 'package:bluewallet_np/screens/transaction_import_screen.dart';
import 'package:bluewallet_np/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('money/sms_channels');

  testWidgets('Shows configured senders and policy below the controls',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getEnabled':
          return true;
        case 'isGranted':
          return true;
        case 'getChannels':
          return ['MYBANK'];
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MaterialApp(home: TransactionImportScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Record transaction alerts'), findsOneWidget);
    expect(find.text('MYBANK'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Things to know'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Things to know'), findsOneWidget);
  });

  testWidgets('Adds several mixed-case senders from one entry', (tester) async {
    final saved = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getEnabled':
        case 'isGranted':
          return true;
        case 'getChannels':
          return saved;
        case 'addChannel':
          saved
              .add(((call.arguments as Map)['sender'] as String).toUpperCase());
          return true;
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MaterialApp(home: TransactionImportScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(TextField), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(
        find.byType(TextField), 'mybank, MYBANK\nnabil; ssf_alert');
    tester.testTextInput.hide();
    await tester.scrollUntilVisible(find.text('Add senders'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Add senders'));
    await tester.pumpAndSettle();
    expect(saved, ['MYBANK', 'NABIL', 'SSF_ALERT']);
    expect(find.text('MYBANK'), findsOneWidget);
    expect(find.text('NABIL'), findsOneWidget);
    expect(find.text('SSF_ALERT'), findsOneWidget);
    final success = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(success.backgroundColor, AppColors.success);
  });

  testWidgets('Requires confirmation before removing a sender', (tester) async {
    final saved = <String>['MYBANK'];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'getEnabled':
        case 'isGranted':
          return true;
        case 'getChannels':
          return saved;
        case 'removeChannel':
          saved.remove((call.arguments as Map)['sender']);
          return null;
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MaterialApp(home: TransactionImportScreen()),
    ));
    await tester.pumpAndSettle();
    final remove = find.widgetWithIcon(IconButton, Icons.delete_outline);
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.text('Remove sender channel?'), findsOneWidget);
    await tester.tap(find.text('No'));
    await tester.pumpAndSettle();
    expect(saved, ['MYBANK']);
    await tester.ensureVisible(remove);
    await tester.pumpAndSettle();
    await tester.tap(remove);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yes'));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
  });
}
