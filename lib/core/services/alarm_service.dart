import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:paapp/core/services/notification_service.dart';

@pragma('vm:entry-point')
Future<void> paappOneShotAlarmCallback(
  int alarmId,
  Map<String, dynamic>? params,
) async {
  final plugin = FlutterLocalNotificationsPlugin();
  const initSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await plugin.initialize(settings: initSettings);
  final androidPlugin = plugin.resolvePlatformSpecificImplementation<
    AndroidFlutterLocalNotificationsPlugin
  >();
  await androidPlugin?.createNotificationChannel(
    const AndroidNotificationChannel(
      NotificationService.channelId,
      NotificationService.channelName,
      description: NotificationService.channelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      showBadge: true,
    ),
  );

  final title = (params?['title'] as String?) ?? 'یادآور زمان‌بندی‌شده';
  final body =
      (params?['body'] as String?) ?? 'موعد یادآوری ثبت‌شده در حسابداری شخصی فرا رسید.';

  await plugin.show(
    id: alarmId,
    title: title,
    body: body,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        NotificationService.channelId,
        NotificationService.channelName,
        channelDescription: NotificationService.channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
      ),
    ),
  );
}

class AlarmService extends GetxService {
  bool _initialized = false;
  Future<AlarmService>? _initFuture;

  Future<AlarmService> init() {
    if (_initialized) return Future.value(this);
    return _initFuture ??= _performInit();
  }

  Future<AlarmService> _performInit() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await AndroidAlarmManager.initialize();
        _initialized = true;
      } catch (_) {
        _initialized = false;
      }
    }
    return this;
  }

  bool get isAvailable => _initialized;

  Future<bool> scheduleOneShotAlarm({
    required int alarmId,
    required Duration delay,
    required String title,
    required String body,
    bool exact = true,
    bool wakeup = true,
  }) async {
    await init();
    if (!_initialized ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return await AndroidAlarmManager.oneShot(
        delay,
        alarmId,
        paappOneShotAlarmCallback,
        exact: exact,
        wakeup: wakeup,
        rescheduleOnReboot: true,
        allowWhileIdle: true,
        params: <String, dynamic>{'title': title, 'body': body},
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelAlarm(int alarmId) async {
    await init();
    if (_initialized && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidAlarmManager.cancel(alarmId);
    }
    return false;
  }
}
