import 'package:flutter/material.dart';

import '../widgets/main_layout.dart';
import 'analytics_screen.dart';
import 'budgets_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

/// Keeps one navigation bar mounted while the five main pages change.
class MainTabsScreen extends StatefulWidget {
  final int initialIndex;

  const MainTabsScreen({super.key, this.initialIndex = 0});

  @override
  State<MainTabsScreen> createState() => _MainTabsScreenState();
}

class _MainTabsScreenState extends State<MainTabsScreen> {
  late int _index = widget.initialIndex;

  Widget _page() => switch (_index) {
        0 => const DashboardScreen(),
        1 => const TransactionsScreen(),
        2 => const AnalyticsScreen(),
        3 => const BudgetsScreen(),
        _ => const SettingsScreen(),
      };

  @override
  Widget build(BuildContext context) => MainLayout(
        currentIndex: _index,
        onTabSelected: (index) => setState(() => _index = index),
        child: _page(),
      );
}
