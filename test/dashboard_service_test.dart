import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bluewallet_np/models/transaction.dart';
import 'package:bluewallet_np/services/dashboard_service.dart';
import 'package:bluewallet_np/services/storage_service.dart';

Transaction entry(String id, DateTime date, double amount,
        {TransactionType type = TransactionType.expense,
        String category = 'Food'}) =>
    Transaction(
        id: id,
        amount: amount,
        type: type,
        category: category,
        note: '',
        date: date,
        account: 'Cash');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'Aggregates the current year/month and keeps latest five without sorting input',
      () {
    final now = DateTime.now();
    final transactions = [
      entry('old', DateTime(now.year - 1, now.month, 1), 900,
          category: 'Travel'),
      entry('income', now, 1000, type: TransactionType.income),
      for (var day = 1; day <= 7; day++)
        entry('expense$day', DateTime(now.year, now.month, day), 10),
    ];
    final result = parseDashboardRecords({
      'transactions': jsonEncode(transactions.map((t) => t.toJson()).toList()),
      'accounts': jsonEncode(
          [Account(id: 'a', name: 'Cash', balance: 42, bank: '').toJson()]),
    });
    expect(result.income, 1000);
    expect(result.expenses, 70);
    expect(result.balance, 42);
    expect(result.topCategory, 'Travel');
    expect(result.transactionCount, 9);
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    expect(result.recentTransactions.map((t) => t.id),
        sorted.take(5).map((t) => t.id));
    expect(transactions.first.id, 'old');
  });

  test('Empty data produces usable personality and totals', () {
    final data = parseDashboardRecords({});
    expect(data.transactionCount, 0);
    expect(data.income, 0);
    expect(data.topCategory, 'N/A');
    expect(data.personality['primary'], isA<String>());
  });

  test('Worker loads fresh records scoped to the current user', () async {
    SharedPreferences.setMockInitialValues({
      'current_user_phone': 'one',
      'transactions_one':
          jsonEncode([entry('one', DateTime.now(), 12).toJson()]),
      'transactions_two':
          jsonEncode([entry('two', DateTime.now(), 99).toJson()]),
    });
    expect((await DashboardService.load()).expenses, 12);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('current_user_phone', 'two');
    expect((await DashboardService.load()).expenses, 99);
    await prefs.setString('transactions_two', 'broken JSON');
    await expectLater(
        DashboardService.load(refresh: true), throwsFormatException);
    await prefs.setString('transactions_two', '[]');
    expect((await DashboardService.load(refresh: true)).transactionCount, 0);
  });
  test('Large histories use the storage worker and retain every record',
      () async {
    final now = DateTime.now();
    final raw =
        jsonEncode(List.generate(2000, (i) => entry('$i', now, 1).toJson()));
    expect(raw.length, greaterThan(64 * 1024));
    SharedPreferences.setMockInitialValues({
      'current_user_phone': 'large',
      'transactions_large': raw,
    });
    final history = await StorageService.getTransactions();
    expect(history.length, 2000);
    expect(history.last.id, '1999');
    final dashboard = await DashboardService.load();
    expect(dashboard.expenses, 2000);
    expect(dashboard.recentTransactions.length, 5);
  });

  test('Queued imports persist once and adjust balances once', () async {
    SharedPreferences.setMockInitialValues({
      'current_user_phone': 'batch',
      'accounts_batch': jsonEncode([
        Account(id: 'cash', name: 'NABIL', balance: 100, bank: '').toJson(),
      ]),
    });
    final alerts = [
      entry('auto_one', DateTime.now(), 20, category: 'Other'),
      entry('auto_two', DateTime.now(), 50,
          type: TransactionType.income, category: 'Other Income'),
    ];
    final imports = alerts
        .map((item) => Transaction(
            id: item.id,
            amount: item.amount,
            type: item.type,
            category: item.category,
            note: 'Auto',
            date: item.date,
            account: 'NABIL'))
        .toList();
    await StorageService.addTransactions(imports);
    await StorageService.addTransactions(imports);
    expect((await StorageService.getTransactions()).length, 2);
    expect((await StorageService.getAccounts()).single.balance, 130);
  });
}
