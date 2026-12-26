import 'package:flutter_test/flutter_test.dart';
import 'package:bluewallet_np/models/transaction.dart';

void main() {
  test('auto source metadata survives local storage encoding', () {
    final original = Transaction(
      id: 'auto_abc',
      amount: 200,
      type: TransactionType.expense,
      category: 'Groceries',
      note: 'Auto: Grocery payment via NABIL',
      date: DateTime(2026, 12, 26),
      account: 'NABIL',
      sourcePackage: 'com.google.android.apps.messaging',
    );
    final restored = Transaction.fromJson(original.toJson());
    expect(restored.isAutoRecorded, isTrue);
    expect(restored.sourcePackage, original.sourcePackage);
    expect(restored.note, original.note);
  });

  test('manual records are not treated as auto records', () {
    final manual = Transaction(
      id: 'manual_123',
      amount: 200,
      type: TransactionType.expense,
      category: 'Other',
      note: 'Auto: entered by user',
      date: DateTime(2026, 12, 26),
      account: 'Cash',
    );
    expect(manual.isAutoRecorded, isFalse);
  });
}
