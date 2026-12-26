import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import '../models/transaction.dart';
import 'auth_service.dart';
import 'dashboard_service.dart';
import 'storage_service.dart';

/// Bridges private structured alerts from Android into the existing local ledger.
class TransactionImportService with WidgetsBindingObserver {
  TransactionImportService._();
  static final instance = TransactionImportService._();
  static const _channel = MethodChannel('money/sms_channels');
  static const _events = EventChannel('money/sms_events');
  StreamSubscription<dynamic>? _subscription;
  Future<void>? _syncing;

  static Future<bool> get granted async =>
      await _channel.invokeMethod<bool>('isGranted') ?? false;
  static Future<bool> get enabled async =>
      await _channel.invokeMethod<bool>('getEnabled') ?? false;
  static Future<void> openAccessSettings() =>
      _channel.invokeMethod<void>('openAccessSettings');
  static Future<void> setEnabled(bool value) =>
      _channel.invokeMethod<void>('setEnabled', {'enabled': value});
  static Future<List<String>> channels() async =>
      (await _channel.invokeListMethod<String>('getChannels')) ?? [];
  static Future<bool> addChannel(String sender) async =>
      await _channel.invokeMethod<bool>('addChannel', {'sender': sender}) ??
      false;
  static Future<void> removeChannel(String sender) =>
      _channel.invokeMethod<void>('removeChannel', {'sender': sender});

  void start() {
    if (_subscription != null) return;
    WidgetsBinding.instance.addObserver(this);
    _subscription = _events.receiveBroadcastStream().listen((_) => sync(),
        onError: (Object error) => debugPrint('Alert stream error: $error'));
    unawaited(sync());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(sync());
  }

  Future<void> sync() =>
      _syncing ??= _sync().whenComplete(() => _syncing = null);

  Future<void> _sync() async {
    if (!await AuthService.isLoggedIn()) return;
    try {
      final pending =
          await _channel.invokeListMethod<dynamic>('getPending') ?? [];
      if (pending.isEmpty) return;
      final categories = await StorageService.getCategories();
      final imported = <Transaction>[];
      final ids = <String>[];
      for (final raw in pending) {
        final alert = Map<String, dynamic>.from(raw as Map);
        final id = alert['id'] as String;
        final amount = (alert['amount'] as num).toDouble();
        final isExpense = alert['isExpense'] as bool;
        final account = alert['account'] as String;
        final date =
            DateTime.fromMillisecondsSinceEpoch((alert['date'] as num).toInt());
        final type =
            isExpense ? TransactionType.expense : TransactionType.income;
        final fallback = isExpense ? 'Other' : 'Other Income';
        final suggested = alert['category'] as String? ?? fallback;
        final category = categories
                .any((item) => item.name == suggested && item.type == type)
            ? suggested
            : categories
                    .any((item) => item.name == fallback && item.type == type)
                ? fallback
                : categories
                        .where((item) => item.type == type)
                        .firstOrNull
                        ?.name ??
                    fallback;
        final remark =
            alert['remark'] as String? ?? 'Auto: Transaction via $account';
        imported.add(Transaction(
          id: id,
          amount: amount,
          type: type,
          category: category,
          note: remark,
          date: date,
          account: account,
          sourcePackage: alert['sourcePackage'] as String?,
        ));
        ids.add(id);
      }
      await StorageService.addTransactions(imported);
      for (final id in ids) {
        await _channel.invokeMethod<void>('acknowledge', {'id': id});
      }
      if (imported.isNotEmpty) DashboardService.clearCache(notify: true);
    } catch (error, stack) {
      debugPrint('Automatic transaction sync failed: $error\n$stack');
    }
  }
}
