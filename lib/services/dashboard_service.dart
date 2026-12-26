import 'dart:convert';
import 'package:flutter/foundation.dart' show compute, ValueNotifier;
import '../models/budget.dart';
import '../models/transaction.dart';
import '../models/user_model.dart';
import 'personality_service.dart';
import 'auth_service.dart';
import 'storage_service.dart';

class DashboardData {
  final UserProfile? user;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<Category> categories;
  final List<Transaction> recentTransactions;
  final int transactionCount;
  final double income;
  final double expenses;
  final double balance;
  final String topCategory;
  final Map<String, dynamic> personality;

  DashboardData(
      {required this.user,
      required this.budgets,
      required this.goals,
      required this.categories,
      required this.recentTransactions,
      required this.transactionCount,
      required this.income,
      required this.expenses,
      required this.balance,
      required this.topCategory,
      required this.personality});
}

class DashboardService {
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);
  static DashboardData? _cached;
  static Future<DashboardData>? _pending;
  static String? _cachedUserId;
  static String? _pendingUserId;
  static int? _pendingGeneration;
  static int _generation = 0;
  static DashboardData? get cached => _cached;

  static Future<DashboardData> load({bool refresh = false}) async {
    final userId = await AuthService.getCurrentUserPhone();
    if (userId == null) throw StateError('No user logged in');
    if (!refresh && _cachedUserId == userId && _cached != null) {
      return _cached!;
    }
    if (_pendingUserId == userId &&
        _pendingGeneration == _generation &&
        _pending != null) return _pending!;
    final generation = _generation;
    _pendingUserId = userId;
    _pendingGeneration = generation;
    final work = _read(userId, generation);
    _pending = work;
    try {
      return await work;
    } finally {
      if (identical(_pending, work)) {
        _pending = null;
        _pendingUserId = null;
        _pendingGeneration = null;
      }
    }
  }

  static Future<DashboardData> _read(String userId, int generation) async {
    final records = await StorageService.getDashboardRecords(userId);
    final data = await compute(parseDashboardRecords, records,
        debugLabel: 'dashboard decode and analysis');
    if (generation == _generation) {
      _cached = data;
      _cachedUserId = userId;
    }
    return data;
  }

  static void clearCache({bool notify = false}) {
    _cached = null;
    _cachedUserId = null;
    _generation++;
    if (notify) changes.value++;
  }
}

/// No plugin calls here: decoding, aggregation and analysis run off the UI isolate.
DashboardData parseDashboardRecords(Map<String, String?> records) {
  List<T> decode<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final raw = records[key];
    if (raw == null) return <T>[];
    return (jsonDecode(raw) as List)
        .map((item) => fromJson(item as Map<String, dynamic>))
        .toList();
  }

  final user = records['user'] == null
      ? null
      : UserProfile.fromJson(jsonDecode(records['user']!));
  final transactions = decode('transactions', Transaction.fromJson);
  final accounts = decode('accounts', Account.fromJson);
  final budgets = decode('budgets', Budget.fromJson);
  final goals = decode('goals', SavingsGoal.fromJson);
  final categories = decode('categories', Category.fromJson);
  final now = DateTime.now();
  double income = 0, expenses = 0;
  final categoryTotals = <String, double>{};
  final recent = <Transaction>[];
  for (final transaction in transactions) {
    if (transaction.date.year == now.year &&
        transaction.date.month == now.month) {
      if (transaction.type == TransactionType.income) {
        income += transaction.amount;
      } else {
        expenses += transaction.amount;
      }
    }
    // Preserve the dashboard's all-time top category.
    if (transaction.type == TransactionType.expense) {
      categoryTotals.update(
          transaction.category, (sum) => sum + transaction.amount,
          ifAbsent: () => transaction.amount);
    }
    // Keep only five entries instead of sorting the entire history.
    final index = recent.indexWhere((t) => transaction.date.isAfter(t.date));
    recent.insert(index < 0 ? recent.length : index, transaction);
    if (recent.length > 5) recent.removeLast();
  }
  final balance = accounts.fold(0.0, (sum, account) => sum + account.balance);
  return DashboardData(
    user: user,
    budgets: budgets,
    goals: goals,
    categories: categories,
    recentTransactions: recent,
    transactionCount: transactions.length,
    income: income,
    expenses: expenses,
    balance: balance,
    topCategory: categoryTotals.isEmpty
        ? 'N/A'
        : categoryTotals.entries
            .reduce((a, b) => a.value > b.value ? a : b)
            .key,
    personality: PersonalityService.analyzeSpendingPersonality(
      transactions: transactions,
      budgets: budgets,
      goals: goals,
      monthlyIncome: income,
      monthlyExpenses: expenses,
      totalBalance: balance,
      currency: user?.preferredCurrency,
    ),
  );
}
