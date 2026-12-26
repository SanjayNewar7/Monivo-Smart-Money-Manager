import 'dart:async';
import 'package:bluewallet_np/models/user_model.dart';
import 'package:bluewallet_np/services/automatic_notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bluewallet_np/services/notification_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'pendingNotificationRequests') {
        return [
          {'id': 1001},
          {'id': 1501},
          {'id': 3000}
        ];
      }
      if (call.method == 'getActiveNotifications') {
        return [
          {'id': 1001},
          {'id': 1600},
          {'id': 4000}
        ];
      }
      return null;
    });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('Range cancellation touches only actual matching IDs, once each',
      () async {
    await NotificationService().cancelNotificationsInRange(1001, 2000);
    final cancelled = calls
        .where((call) => call.method == 'cancel')
        .map((call) => (call.arguments as Map)['id']);
    expect(cancelled, unorderedEquals([1001, 1501, 1600]));
    expect(
        calls.length, 5); // Two inventory reads, three cancellations, not 1000.
  });
  test('Older Android still cancels pending notifications', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'pendingNotificationRequests') {
        return [
          {'id': 1001}
        ];
      }
      if (call.method == 'getActiveNotifications') {
        throw PlatformException(code: 'unsupported_os_version');
      }
      return null;
    });
    await NotificationService().cancelNotificationsInRange(1001, 2000);
    expect(calls.where((call) => call.method == 'cancel').length, 1);
  });
  test('Concurrent notification updates do not overlap platform work',
      () async {
    final gate = Completer<void>();
    var cancellations = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'cancelAll') {
        cancellations++;
        if (cancellations == 1) await gate.future;
      }
      return null;
    });
    final user = UserProfile(
        id: 'test', name: 'Test', phone: 'test', notificationsEnabled: false);
    Future<void> schedule() =>
        AutomaticNotificationService().scheduleAllNotifications(
            user: user, transactions: [], budgets: [], goals: []);
    final first = schedule();
    final second = schedule();
    await Future<void>.delayed(Duration.zero);
    expect(cancellations, 1);
    gate.complete();
    await Future.wait([first, second]);
    expect(cancellations, 2);
  });
}
