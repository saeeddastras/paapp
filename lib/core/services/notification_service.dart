import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/services/alarm_service.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ScheduledReminderPayload {
  final int notificationId;
  final String title;
  final String body;
  final DateTime scheduledLocalDateTime;
  final String? payload;

  const ScheduledReminderPayload({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.scheduledLocalDateTime,
    this.payload,
  });
}

class ReminderPermissionStatus {
  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
  final int pendingCount;

  const ReminderPermissionStatus({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
    required this.pendingCount,
  });

  bool get isAllOptimal => notificationsEnabled && exactAlarmsAllowed;
}

/// Abstract backend adapter so [NotificationService] concurrency, 45-day
/// rolling window filtering, and ID-scoping can be unit-tested cleanly without
/// requiring Android platform channels.
abstract class NotificationPluginAdapter {
  Future<bool> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  });
  Future<void> createAndroidChannel(AndroidNotificationChannel channel);
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails();
  Future<bool?> requestAndroidNotificationsPermission();
  Future<bool?> requestAndroidExactAlarmsPermission();
  Future<bool?> areAndroidNotificationsEnabled();
  Future<bool?> canAndroidScheduleExactNotifications();
  Future<bool?> openAndroidNotificationSettings();
  Future<bool?> requestIosPermissions();
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  });
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
  });
  Future<List<PendingNotificationRequest>> pendingNotificationRequests();
  Future<void> cancel({required int id});
  Future<void> cancelAll();
}

class _FlutterLocalNotificationsAdapter implements NotificationPluginAdapter {
  final FlutterLocalNotificationsPlugin _plugin;

  _FlutterLocalNotificationsAdapter([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async {
    final result = await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
    );
    return result ?? true;
  }

  @override
  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {
    await _android?.createNotificationChannel(channel);
  }

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() {
    return _plugin.getNotificationAppLaunchDetails();
  }

  @override
  Future<bool?> requestAndroidNotificationsPermission() async {
    return _android?.requestNotificationsPermission();
  }

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() async {
    return _android?.requestExactAlarmsPermission();
  }

  @override
  Future<bool?> areAndroidNotificationsEnabled() async {
    return _android?.areNotificationsEnabled();
  }

  @override
  Future<bool?> canAndroidScheduleExactNotifications() async {
    return _android?.canScheduleExactNotifications();
  }

  @override
  Future<bool?> openAndroidNotificationSettings() async {
    return _android?.openAppNotificationSettings();
  }

  @override
  Future<bool?> requestIosPermissions() async {
    return _ios?.requestPermissions(alert: true, badge: true, sound: true);
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) {
    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  @override
  Future<void> zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
  }) {
    return _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: androidScheduleMode,
      payload: payload,
    );
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() {
    return _plugin.pendingNotificationRequests();
  }

  @override
  Future<void> cancel({required int id}) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();
}

class NotificationService extends GetxService {
  static const String channelId = 'paapp_reminders_v2';
  static const String channelName = 'یادآوری اقساط، قبوض و چک‌ها';
  static const String channelDesc =
      'هشدارهای زمان‌بندی‌شده سررسید اقساط، هزینه‌های ثابت و چک‌ها';
  static const int rollingWindowDays = 45;
  static const int testAlarmNotificationId = 999000001;
  static const int testInstantNotificationId = 999000000;

  final NotificationPluginAdapter _adapter;
  final AlarmService? _nativeAlarmService;

  NotificationService({
    NotificationPluginAdapter? adapter,
    AlarmService? nativeAlarmService,
  })  : _adapter = adapter ?? _FlutterLocalNotificationsAdapter(),
        _nativeAlarmService = nativeAlarmService ??
            (adapter == null &&
                    !kIsWeb &&
                    defaultTargetPlatform == TargetPlatform.android
                ? AlarmService()
                : null);

  bool _initialized = false;
  Future<NotificationService>? _initFuture;
  Future<void> _syncQueue = Future<void>.value();
  bool _autoPromptedThisSession = false;
  String? _pendingLaunchPayload;
  bool _launchPayloadChecked = false;

  final RxBool notificationsGranted = true.obs;
  final RxBool exactAlarmsGranted = true.obs;
  final RxBool fullScreenIntentGranted = true.obs;
  final RxInt pendingRemindersCount = 0.obs;
  final RxnString lastSyncError = RxnString();

  /// Resolves a deterministic reminder timestamp.
  /// If [targetLocalDateTime] has already passed earlier on the **same local
  /// calendar day** as [now], moves it to the next deterministic catch-up hour
  /// today (`15`, `18`, `21`, preserving [targetLocalDateTime.minute]) so
  /// commitments created after morning hours still fire today without causing
  /// duplicate notifications on repeated app launches.
  static DateTime? resolveReminderScheduleTime(
    DateTime targetLocalDateTime, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    if (targetLocalDateTime.isAfter(current)) {
      return targetLocalDateTime;
    }

    final isSameLocalDay =
        targetLocalDateTime.year == current.year &&
        targetLocalDateTime.month == current.month &&
        targetLocalDateTime.day == current.day;
    if (!isSameLocalDay) {
      return null;
    }

    const catchUpHours = [15, 18, 21];
    for (final hour in catchUpHours) {
      final candidate = DateTime(
        current.year,
        current.month,
        current.day,
        hour,
        targetLocalDateTime.minute,
      );
      if (candidate.isAfter(current)) {
        return candidate;
      }
    }
    return null;
  }

  Future<NotificationService> init() {
    if (_initialized) return Future.value(this);
    return _initFuture ??= _performInit();
  }

  Future<NotificationService> _performInit() async {
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Tehran'));
    } catch (_) {
      // Fallback to default local if timezone DB lacks key in test env.
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    try {
      final ok = await _adapter.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
      );
      if (ok && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await _adapter.createAndroidChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDesc,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            enableLights: true,
            showBadge: true,
            audioAttributesUsage: AudioAttributesUsage.notification,
          ),
        );
      }
      _initialized = ok;
    } catch (_) {
      _initialized = false;
    }

    if (_initialized) {
      await refreshStatus();
    }
    return this;
  }

  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await init();
    }
  }

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _syncQueue = _syncQueue
        .catchError((_) {})
        .then((_) async {
          try {
            final res = await action();
            if (!completer.isCompleted) {
              completer.complete(res);
            }
          } catch (e, st) {
            if (!completer.isCompleted) {
              completer.completeError(e, st);
            }
          }
        });
    return completer.future;
  }

  void _onNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.trim().isEmpty) return;
    if (Get.key.currentState == null) {
      _pendingLaunchPayload = payload;
      return;
    }
    _navigateForPayload(payload);
  }

  Future<void> handleLaunchNotificationIfNeeded() async {
    await _ensureInitialized();
    if (!_initialized) return;

    if (!_launchPayloadChecked) {
      _launchPayloadChecked = true;
      try {
        final launchDetails = await _adapter.getNotificationAppLaunchDetails();
        final didLaunch = launchDetails?.didNotificationLaunchApp ?? false;
        final payload = launchDetails?.notificationResponse?.payload;
        if (didLaunch && payload != null && payload.trim().isNotEmpty) {
          _pendingLaunchPayload ??= payload;
        }
      } catch (_) {
        // Ignore in tests or unsupported platforms.
      }
    }

    final pending = _pendingLaunchPayload;
    if (pending != null && pending.trim().isNotEmpty) {
      _pendingLaunchPayload = null;
      _navigateForPayload(pending);
    }
  }

  void _navigateForPayload(String payload) {
    final parts = payload.split(':');
    final kind = parts.first;
    final id = parts.length > 1 ? int.tryParse(parts[1]) : null;

    switch (kind) {
      case 'installment_plan':
        if (id != null) {
          Get.toNamed(AppRoutes.installmentPlanDetail, arguments: id);
        } else if (Get.isRegistered<MainNavigationController>()) {
          Get.find<MainNavigationController>().goToInstallments(subTabIndex: 0);
        }
      case 'recurring_bill':
      case 'recurring_bill_renew':
        if (id != null) {
          Get.toNamed(AppRoutes.recurringBillDetail, arguments: id);
        } else if (Get.isRegistered<MainNavigationController>()) {
          Get.find<MainNavigationController>().goToInstallments(subTabIndex: 1);
        }
      case 'cheque':
        if (Get.isRegistered<MainNavigationController>()) {
          Get.find<MainNavigationController>().goToInstallments(subTabIndex: 2);
        }
      case 'person':
        if (id != null) {
          Get.toNamed(AppRoutes.personDetail, arguments: id);
        } else if (Get.isRegistered<MainNavigationController>()) {
          Get.find<MainNavigationController>().goToPersons();
        }
      case 'test_alarm':
      default:
        break;
    }
  }

  Future<ReminderPermissionStatus> refreshStatus() async {
    await _ensureInitialized();
    if (!_initialized || kIsWeb) {
      return const ReminderPermissionStatus(
        notificationsEnabled: false,
        exactAlarmsAllowed: false,
        pendingCount: 0,
      );
    }

    var notifOk = true;
    var exactOk = true;
    var fullScreenOk = true;
    var pendingCount = 0;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        notifOk = (await _adapter.areAndroidNotificationsEnabled()) ?? true;
        final nativeAlarms = _nativeAlarmService;
        if (nativeAlarms != null) {
          exactOk = await nativeAlarms.canScheduleExactAlarms();
          fullScreenOk = await nativeAlarms.canUseFullScreenIntent();
          final nativePending = await nativeAlarms.getScheduledAlarms();
          pendingCount = nativePending.length;
        } else {
          exactOk =
              (await _adapter.canAndroidScheduleExactNotifications()) ?? true;
          final pending = await _adapter.pendingNotificationRequests();
          pendingCount = pending.length;
        }
      } else {
        final pending = await _adapter.pendingNotificationRequests();
        pendingCount = pending.length;
      }
    } catch (_) {
      // Keep safe defaults in unsupported/test environments.
    }

    notificationsGranted.value = notifOk;
    exactAlarmsGranted.value = exactOk;
    fullScreenIntentGranted.value = fullScreenOk;
    pendingRemindersCount.value = pendingCount;

    return ReminderPermissionStatus(
      notificationsEnabled: notifOk,
      exactAlarmsAllowed: exactOk,
      pendingCount: pendingCount,
    );
  }

  Future<bool> requestPermissionsIfNeeded({
    bool requestExactAlarms = false,
    bool onlyOncePerSession = false,
  }) async {
    if (onlyOncePerSession && _autoPromptedThisSession) {
      return notificationsGranted.value;
    }
    _autoPromptedThisSession = true;

    await _ensureInitialized();
    if (!_initialized || kIsWeb) return false;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final alreadyEnabled =
            (await _adapter.areAndroidNotificationsEnabled()) ?? false;
        if (!alreadyEnabled) {
          await _adapter.requestAndroidNotificationsPermission();
        }
        if (requestExactAlarms) {
          final canExact =
              (await _adapter.canAndroidScheduleExactNotifications()) ?? false;
          if (!canExact) {
            await _adapter.requestAndroidExactAlarmsPermission();
          }
        }
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _adapter.requestIosPermissions();
      }
    } catch (_) {
      // Safe no-op in unsupported environments.
    }

    final status = await refreshStatus();
    return status.notificationsEnabled;
  }

  Future<bool> requestExactAlarmsPermission() async {
    await _ensureInitialized();
    if (!_initialized ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      await _adapter.requestAndroidExactAlarmsPermission();
    } catch (_) {
      return false;
    }
    final status = await refreshStatus();
    return status.exactAlarmsAllowed;
  }

  Future<bool> openAppNotificationSettings() async {
    await _ensureInitialized();
    if (!_initialized ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return (await _adapter.openAndroidNotificationSettings()) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openFullScreenIntentSettings() async {
    final nativeAlarms = _nativeAlarmService;
    if (nativeAlarms == null) return false;
    return nativeAlarms.openFullScreenIntentSettings();
  }

  Future<List<PendingNotificationRequest>> getPendingReminders() async {
    await _ensureInitialized();
    if (!_initialized) return const [];
    try {
      final nativeAlarms = _nativeAlarmService;
      if (nativeAlarms != null) {
        final alarms = await nativeAlarms.getScheduledAlarms();
        final list = alarms
            .map(
              (a) => PendingNotificationRequest(
                a.id,
                a.title,
                a.body,
                a.payload,
              ),
            )
            .toList();
        pendingRemindersCount.value = list.length;
        return list;
      }
      final list = await _adapter.pendingNotificationRequests();
      pendingRemindersCount.value = list.length;
      return list;
    } catch (_) {
      return const [];
    }
  }

  NotificationDetails _buildNotificationDetails({
    AndroidNotificationCategory category = AndroidNotificationCategory.reminder,
    AudioAttributesUsage audioUsage = AudioAttributesUsage.notification,
  }) {
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDesc,
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      category: category,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: audioUsage,
      styleInformation: const BigTextStyleInformation(''),
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(android: androidDetails, iOS: darwinDetails);
  }

  Future<bool> showInstantNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await _ensureInitialized();
    if (!_initialized) return false;
    await requestPermissionsIfNeeded();
    try {
      await _adapter.show(
        id: id,
        title: title,
        body: body,
        details: _buildNotificationDetails(),
        payload: payload,
      );
      return true;
    } catch (e) {
      lastSyncError.value = e.toString();
      return false;
    }
  }

  Future<bool> scheduleTestAlarm({int delaySeconds = 10}) async {
    await _ensureInitialized();
    if (!_initialized) return false;
    await requestPermissionsIfNeeded();

    return _runSerialized(() async {
      final clampedSeconds = delaySeconds.clamp(3, 300);
      final nativeAlarms = _nativeAlarmService;
      if (nativeAlarms != null) {
        try {
          await _adapter.cancel(id: testAlarmNotificationId);
        } catch (_) {}
        final ok = await nativeAlarms.scheduleAlarm(
          alarmId: testAlarmNotificationId,
          triggerAt: DateTime.now().add(Duration(seconds: clampedSeconds)),
          title: 'تست آلارم حسابداری شخصی',
          body:
              'این زنگ آلارم واقعی با AlarmManager ثبت شده و حتی با بسته بودن اپ به صدا درمی‌آید.',
          payload: 'test_alarm',
          scope: 'test',
        );
        lastSyncError.value =
            ok ? null : 'ثبت آلارم واقعی روی AlarmManager انجام نشد.';
        await refreshStatus();
        return ok;
      }

      try {
        await _adapter.cancel(id: testAlarmNotificationId);
      } catch (_) {}

      final canExact = (!kIsWeb &&
              defaultTargetPlatform == TargetPlatform.android)
          ? ((await _adapter.canAndroidScheduleExactNotifications()) ?? false)
          : true;
      final scheduleDate = tz.TZDateTime.from(
        DateTime.now().add(Duration(seconds: clampedSeconds)),
        tz.local,
      );
      final details = _buildNotificationDetails(
        category: AndroidNotificationCategory.alarm,
      );

      final primaryMode = canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      try {
        await _adapter.zonedSchedule(
          id: testAlarmNotificationId,
          title: 'تست آلارم حسابداری شخصی',
          body:
              'این اعلان آزمایشی تایید می‌کند که زمان‌بندی آلارم‌ها در دستگاه شما فعال است.',
          scheduledDate: scheduleDate,
          details: details,
          androidScheduleMode: primaryMode,
          payload: 'test_alarm',
        );
        lastSyncError.value = null;
        await refreshStatus();
        return true;
      } catch (e) {
        if (primaryMode != AndroidScheduleMode.inexactAllowWhileIdle) {
          try {
            await _adapter.zonedSchedule(
              id: testAlarmNotificationId,
              title: 'تست آلارم حسابداری شخصی',
              body:
                  'این اعلان آزمایشی تایید می‌کند که زمان‌بندی آلارم‌ها در دستگاه شما فعال است.',
              scheduledDate: scheduleDate,
              details: details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              payload: 'test_alarm',
            );
            lastSyncError.value = null;
            await refreshStatus();
            return true;
          } catch (fallbackErr) {
            lastSyncError.value = fallbackErr.toString();
            return false;
          }
        }
        lastSyncError.value = e.toString();
        return false;
      }
    });
  }

  /// Replaces all scheduled reminders inside the 45-day rolling window.
  Future<void> syncRollingWindowReminders(
    List<ScheduledReminderPayload> reminders,
  ) async {
    await syncScopedRollingWindowReminders(
      ownsId: (_) => true,
      reminders: reminders,
      cancelAllWhenUnscoped: true,
      scope: 'default',
    );
  }

  /// Replaces only scheduled reminders matching [ownsId] inside the 45-day
  /// rolling window, serialized via an async queue so concurrent feature syncs
  /// (installments, bills, cheques, persons) never race or wipe each other.
  Future<void> syncScopedRollingWindowReminders({
    required bool Function(int id) ownsId,
    required List<ScheduledReminderPayload> reminders,
    bool cancelAllWhenUnscoped = false,
    String scope = 'default',
  }) async {
    await _ensureInitialized();
    if (!_initialized) return;

    await _runSerialized(() async {
      try {
        final now = DateTime.now();
        final windowEnd = now.add(const Duration(days: rollingWindowDays));
        final filtered = reminders
            .where(
              (r) =>
                  r.scheduledLocalDateTime.isAfter(now) &&
                  !r.scheduledLocalDateTime.isAfter(windowEnd),
            )
            .toList()
          ..sort(
            (a, b) =>
                a.scheduledLocalDateTime.compareTo(b.scheduledLocalDateTime),
          );

        final nativeAlarms = _nativeAlarmService;
        if (nativeAlarms != null) {
          // Clear any legacy plugin notifications in this scope so users do
          // not receive both a quiet ping and a ringing alarm.
          try {
            if (cancelAllWhenUnscoped) {
              await _adapter.cancelAll();
            } else {
              final pending = await _adapter.pendingNotificationRequests();
              for (final req in pending) {
                if (ownsId(req.id)) {
                  await _adapter.cancel(id: req.id);
                }
              }
            }
          } catch (_) {}

          final entries = filtered
              .take(60)
              .map(
                (item) => NativeAlarmEntry(
                  id: item.notificationId,
                  title: item.title,
                  body: item.body,
                  triggerAtEpoch:
                      item.scheduledLocalDateTime.millisecondsSinceEpoch,
                  payload: item.payload,
                  scope: scope,
                ),
              )
              .toList();
          if (cancelAllWhenUnscoped) {
            await nativeAlarms.cancelAllAlarms();
          }
          await nativeAlarms.replaceScopedAlarms(
            scope: scope,
            alarms: entries,
          );
          lastSyncError.value = null;
          await refreshStatus();
          return;
        }

        var remainingBudget = 60;
        if (cancelAllWhenUnscoped) {
          await _adapter.cancelAll();
        } else {
          final pending = await _adapter.pendingNotificationRequests();
          var otherCount = 0;
          for (final req in pending) {
            if (ownsId(req.id)) {
              await _adapter.cancel(id: req.id);
            } else {
              otherCount++;
            }
          }
          remainingBudget = (60 - otherCount).clamp(0, 60);
        }
        if (remainingBudget == 0) return;

        final details = _buildNotificationDetails();

        final canExact = (!kIsWeb &&
                defaultTargetPlatform == TargetPlatform.android)
            ? ((await _adapter.canAndroidScheduleExactNotifications()) ?? false)
            : true;
        final primaryMode = canExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle;

        String? firstItemError;
        // Keep well below iOS 64-notification OS limit across all scopes.
        for (final item in filtered.take(remainingBudget)) {
          final tzDate = tz.TZDateTime.from(
            item.scheduledLocalDateTime,
            tz.local,
          );
          try {
            await _adapter.zonedSchedule(
              id: item.notificationId,
              title: item.title,
              body: item.body,
              scheduledDate: tzDate,
              details: details,
              androidScheduleMode: primaryMode,
              payload: item.payload,
            );
          } catch (e) {
            if (primaryMode != AndroidScheduleMode.inexactAllowWhileIdle) {
              try {
                await _adapter.zonedSchedule(
                  id: item.notificationId,
                  title: item.title,
                  body: item.body,
                  scheduledDate: tzDate,
                  details: details,
                  androidScheduleMode:
                      AndroidScheduleMode.inexactAllowWhileIdle,
                  payload: item.payload,
                );
                continue;
              } catch (fallbackErr) {
                firstItemError ??= fallbackErr.toString();
              }
            } else {
              firstItemError ??= e.toString();
            }
          }
        }

        lastSyncError.value = firstItemError;
        await refreshStatus();
      } catch (e) {
        lastSyncError.value = e.toString();
      }
    });
  }

  Future<void> cancel(int id) async {
    await _ensureInitialized();
    if (!_initialized) return;
    await _runSerialized(() async {
      await _nativeAlarmService?.cancelAlarm(id);
      await _adapter.cancel(id: id);
      await refreshStatus();
    });
  }

  Future<void> cancelAll() async {
    await _ensureInitialized();
    if (!_initialized) return;
    await _runSerialized(() async {
      await _nativeAlarmService?.cancelAllAlarms();
      await _adapter.cancelAll();
      await refreshStatus();
    });
  }
}
