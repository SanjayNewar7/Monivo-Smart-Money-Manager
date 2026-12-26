import 'package:bluewallet_np/services/storage_service.dart';
import 'package:bluewallet_np/services/transaction_import_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('money/sms_channels');

  test('Import keeps inferred category and remark, and replay is idempotent',
      () async {
    SharedPreferences.setMockInitialValues({'current_user_phone': 'import'});
    final acknowledged = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getPending') {
        return [
          {
            'id': 'auto_grocery',
            'amount': 400.0,
            'isExpense': true,
            'account': 'NABIL',
            'date': 1766380000000,
            'category': 'Groceries',
            'remark': 'Auto: Grocery payment via NABIL',
            'sourcePackage': 'com.google.android.apps.messaging',
          }
        ];
      }
      if (call.method == 'acknowledge') {
        acknowledged.add((call.arguments as Map)['id'] as String);
      }
      return null;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    await TransactionImportService.instance.sync();
    await TransactionImportService.instance.sync();
    final transactions = await StorageService.getTransactions();
    expect(transactions, hasLength(1));
    expect(transactions.single.category, 'Groceries');
    expect(transactions.single.note, 'Auto: Grocery payment via NABIL');
    expect(transactions.single.sourcePackage, 'com.google.android.apps.messaging');
    expect(acknowledged, ['auto_grocery', 'auto_grocery']);
  });
}
