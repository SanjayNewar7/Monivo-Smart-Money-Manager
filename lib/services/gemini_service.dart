// lib/services/gemini_service.dart
import 'package:http/http.dart' as http;
import 'dart:convert';

class GeminiService {
  static const String _backendUrl = String.fromEnvironment(
    'MONIVO_AI_BACKEND_URL',
    defaultValue: 'https://monivo-backend.vercel.app/api/chat',
  );
  static const Duration _timeout = Duration(seconds: 35);

  static bool needsCurrentWebInformation(String query) => RegExp(
        r'\b(news|exchange rate|interest rate|inflation|tax|law|regulation|market|stock|crypto|price|fuel rate|gold rate)\b',
        caseSensitive: false,
      ).hasMatch(query);

  Future<String> getFinancialAdvice(
    String userQuery,
    FinancialContext context,
  ) async {
    final needsWeb = needsCurrentWebInformation(userQuery);
    try {
      final response = await http
          .post(
            Uri.parse(_backendUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'prompt': userQuery,
              'financialContext': context.toJson(),
              'requestedAt': DateTime.now().toUtc().toIso8601String(),
              'requiresCurrentInfo': needsWeb,
            }),
          )
          .timeout(_timeout);
      if (response.statusCode != 200) {
        return 'Monivo AI is unavailable right now. Please try again.';
      }
      final data = jsonDecode(response.body);
      if (data is! Map || data['success'] != true || data['text'] is! String) {
        return 'Monivo AI could not answer right now. Please try again.';
      }
      final answer = (data['text'] as String).trim();
      if (answer.isEmpty) {
        return 'Monivo AI returned an empty answer. Please try again.';
      }
      final sources = (data['sources'] is List)
          ? (data['sources'] as List)
              .whereType<Map>()
              .where((source) => source['url'] is String)
              .map((source) => source['url'] as String)
              .where((url) => Uri.tryParse(url)?.isScheme('https') == true)
              .toSet()
              .take(3)
              .toList()
          : <String>[];
      if (needsWeb && data['webGrounded'] != true) {
        return 'I could not verify current information from live sources. Please try again later.';
      }
      return sources.isEmpty
          ? answer
          : '$answer\n\nSources: ${sources.join(' • ')}';
    } catch (_) {
      return 'Monivo AI is unavailable right now. Check your connection and try again.';
    }
  }
}

// FinancialContext with toJson method
class FinancialContext {
  final String userName;
  final String currency;
  final String? occupation;
  final String? location;
  final double monthlyIncome;
  final double monthlyExpenses;
  final double monthlySavings;
  final double savingsRate;
  final double expenseToIncomeRatio;
  final String topCategory;
  final double topCategoryAmount;
  final double topCategoryPercentage;
  final int categoryCount;
  final double dailyAverageSpend;
  final int budgetCount;
  final int budgetsOnTrack;
  final int budgetsAtRisk;
  final int budgetsExceeded;
  final String topBudgetInfo;
  final int goalCount;
  final int goalsOnTrack;
  final int goalsBehind;
  final double totalGoalTarget;
  final double totalGoalCurrent;
  final double overallGoalProgress;
  final String goalNames;
  final int accountCount;
  final double totalBalance;
  final String primaryAccountInfo;
  final int transactionCount;
  final int currentMonthTransactionCount;
  final String? mostActiveSpendingDay;
  final String recentTransactions;

  FinancialContext({
    required this.userName,
    required this.currency,
    this.occupation,
    this.location,
    required this.monthlyIncome,
    required this.monthlyExpenses,
    required this.monthlySavings,
    required this.savingsRate,
    required this.expenseToIncomeRatio,
    required this.topCategory,
    required this.topCategoryAmount,
    required this.topCategoryPercentage,
    required this.categoryCount,
    required this.dailyAverageSpend,
    required this.budgetCount,
    required this.budgetsOnTrack,
    required this.budgetsAtRisk,
    required this.budgetsExceeded,
    required this.topBudgetInfo,
    required this.goalCount,
    required this.goalsOnTrack,
    required this.goalsBehind,
    required this.totalGoalTarget,
    required this.totalGoalCurrent,
    required this.overallGoalProgress,
    required this.goalNames,
    required this.accountCount,
    required this.totalBalance,
    required this.primaryAccountInfo,
    required this.transactionCount,
    required this.currentMonthTransactionCount,
    this.mostActiveSpendingDay,
    required this.recentTransactions,
  });

  Map<String, dynamic> toJson() {
    return {
      'userName': userName,
      'currency': currency,
      'occupation': occupation,
      'location': location,
      'monthlyIncome': monthlyIncome,
      'monthlyExpenses': monthlyExpenses,
      'monthlySavings': monthlySavings,
      'savingsRate': savingsRate,
      'expenseToIncomeRatio': expenseToIncomeRatio,
      'topCategory': topCategory,
      'topCategoryAmount': topCategoryAmount,
      'topCategoryPercentage': topCategoryPercentage,
      'categoryCount': categoryCount,
      'dailyAverageSpend': dailyAverageSpend,
      'budgetCount': budgetCount,
      'budgetsOnTrack': budgetsOnTrack,
      'budgetsAtRisk': budgetsAtRisk,
      'budgetsExceeded': budgetsExceeded,
      'topBudgetInfo': topBudgetInfo,
      'goalCount': goalCount,
      'goalsOnTrack': goalsOnTrack,
      'goalsBehind': goalsBehind,
      'totalGoalTarget': totalGoalTarget,
      'totalGoalCurrent': totalGoalCurrent,
      'overallGoalProgress': overallGoalProgress,
      'goalNames': goalNames,
      'accountCount': accountCount,
      'totalBalance': totalBalance,
      'primaryAccountInfo': primaryAccountInfo,
      'transactionCount': transactionCount,
      'currentMonthTransactionCount': currentMonthTransactionCount,
      'mostActiveSpendingDay': mostActiveSpendingDay,
      'recentTransactions': recentTransactions,
    };
  }
}
