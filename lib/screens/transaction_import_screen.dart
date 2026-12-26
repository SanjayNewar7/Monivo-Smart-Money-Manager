import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../services/transaction_import_service.dart';
import '../utils/app_colors.dart';

class TransactionImportScreen extends StatefulWidget {
  const TransactionImportScreen({super.key});

  @override
  State<TransactionImportScreen> createState() =>
      _TransactionImportScreenState();
}

class _TransactionImportScreenState extends State<TransactionImportScreen>
    with WidgetsBindingObserver {
  bool _enabled = false;
  bool _granted = false;
  bool _busy = false;
  bool _adding = false;
  List<String> _channels = [];
  String? _error;
  final _sender = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sender.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    try {
      final enabled = await TransactionImportService.enabled;
      final granted = await TransactionImportService.granted;
      final channels = await TransactionImportService.channels();
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _granted = granted;
        _channels = channels;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not read alert settings.');
    }
  }

  Future<void> _toggle(bool enabled) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await TransactionImportService.setEnabled(enabled);
      await _load();
      if (enabled && !_granted) {
        await TransactionImportService.openAccessSettings();
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not change alert settings.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    if (_adding) return;
    final senders = _sender.text
        .split(RegExp(r'[,;\n]+'))
        .map((sender) => sender.trim())
        .where((sender) => sender.isNotEmpty)
        .toSet();
    if (senders.isEmpty) {
      setState(() => _error = 'Enter at least one SMS sender name.');
      return;
    }
    setState(() => _adding = true);
    try {
      final existing = _channels.map((sender) => sender.toUpperCase()).toSet();
      final failed = <String>[];
      var addedCount = 0;
      for (final sender in senders) {
        final normalized = sender.toUpperCase();
        if (existing.contains(normalized)) continue;
        final added = await TransactionImportService.addChannel(sender);
        if (added) {
          existing.add(normalized);
          addedCount++;
        } else {
          failed.add(sender);
        }
      }
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      _sender.text = failed.join(', ');
      if (failed.isNotEmpty) {
        setState(() => _error =
            'Could not add: ${failed.join(', ')}. Use 3 to 16 letters, numbers, hyphens or underscores.');
      } else if (addedCount > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            content: Row(children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 10),
              Text(
                  '$addedCount sender${addedCount == 1 ? '' : 's'} added successfully'),
            ]),
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save this sender.');
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _confirmRemove(String sender) async {
    final primary = context.read<ThemeProvider>().primaryColor;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Remove sender channel?'),
        content: Text('Stop recognizing transaction alerts from $sender?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: primary),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await TransactionImportService.removeChannel(sender);
      await _load();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not remove $sender.');
    }
  }

  Widget _card(List<Widget> children) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)
          ],
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: children),
      );

  @override
  Widget build(BuildContext context) {
    final primary = context.watch<ThemeProvider>().primaryColor;
    return Scaffold(
      backgroundColor: AppColors.lightGray,
      appBar: AppBar(
        title: const Text('Automatic transactions'),
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        _card([
          Row(children: [
            Icon(Icons.account_balance_wallet_outlined, color: primary),
            const SizedBox(width: 10),
            const Expanded(
                child: Text('Record transaction alerts',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
            Switch(
                value: _enabled,
                activeThumbColor: primary,
                onChanged: _busy ? null : _toggle),
          ]),
          const SizedBox(height: 8),
          const Text(
              'Add bank and wallet payments automatically, with a category and a short remark.'),
          const SizedBox(height: 12),
          Row(children: [
            Icon(_granted ? Icons.check_circle_outline : Icons.info_outline,
                color: _granted ? AppColors.success : primary, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text(_granted
                    ? 'Notification access is allowed'
                    : 'Notification access is needed to read alerts')),
          ]),
          if (_enabled && !_granted) ...[
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: TransactionImportService.openAccessSettings,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open Android notification settings'),
            ),
          ],
        ]),
        _card([
          Text('Your SMS sender channels',
              style: TextStyle(
                  color: primary, fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text(
              'Add bank sender names to recognize their transaction alerts. Built-in Nepal bank senders already work.'),
          const SizedBox(height: 16),
          const Text('Sender names',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _sender,
            textCapitalization: TextCapitalization.none,
            keyboardType: TextInputType.multiline,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'nabil, ssf_alert',
              hintStyle: const TextStyle(color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.lightGray,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
              'Separate multiple names with commas or new lines. Case does not matter.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _adding ? null : _add,
              icon: const Icon(Icons.add),
              label: const Text('Add senders'),
            ),
          ),
          const SizedBox(height: 14),
          if (_channels.isEmpty)
            const Text('No custom senders added yet.',
                style: TextStyle(color: AppColors.textSecondary)),
          for (final sender in _channels)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: primary.withValues(alpha: 0.1),
                child: Icon(Icons.sms_outlined, color: primary),
              ),
              title: Text(sender),
              subtitle: const Text('Custom SMS sender'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Remove $sender',
                onPressed: () => _confirmRemove(sender),
              ),
            ),
        ]),
        _card([
          Text('Things to know',
              style: TextStyle(
                  color: primary, fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          const Text(
              'Monivo checks alerts only from your default SMS app, eSewa and Khalti. SMS alerts must match a built-in or custom sender.'),
          const SizedBox(height: 10),
          const Text(
              'OTP, PIN and password alerts are discarded. Message text is never saved; only parsed transaction details and a duplicate-check ID stay on your device.'),
          const SizedBox(height: 10),
          const Text(
              'Categories and remarks are inferred from alert wording. Review imported transactions and edit any that need correction. Turning this off clears pending alerts.'),
        ]),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ]),
    );
  }
}
