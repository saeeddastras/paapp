import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class NativeAlarmEntry {
  final int id;
  final String title;
  final String body;
  final int triggerAtEpoch;
  final String? payload;
  final String scope;

  const NativeAlarmEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.triggerAtEpoch,
    this.payload,
    this.scope = 'default',
  });

  factory NativeAlarmEntry.fromMap(Map<dynamic, dynamic> map) {
    return NativeAlarmEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      title: (map['title'] as String?) ?? 'یادآور حسابداری شخصی',
      body: (map['body'] as String?) ?? 'موعد یادآوری ثبت‌شده فرا رسید.',
      triggerAtEpoch: (map['triggerAtEpoch'] as num?)?.toInt() ?? 0,
      payload: map['payload'] as String?,
      scope: (map['scope'] as String?) ?? 'default',
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'title': title,
        'body': body,
        'triggerAtEpoch': triggerAtEpoch,
        if (payload != null) 'payload': payload,
        'scope': scope,
      };
}

/// Manages real Android ringing alarms backed by native `AlarmManager.setAlarmClock`
/// + foreground ringing `Service` (`STREAM_ALARM` + vibration) + full-screen
/// lockscreen `AlarmActivity`.
///
/// Works reliably even when the app is completely closed/killed or in deep Doze,
/// without requiring a headless Flutter/Dart isolate.
class AlarmService extends GetxService {
  static const MethodChannel _channel =
      MethodChannel('com.sdco.app.paapp/alarm');

  bool _initialized = false;

  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get isAvailable => _initialized && isSupported;

  Future<AlarmService> init() async {
    _initialized = isSupported;
    return this;
  }

  Future<bool> scheduleAlarm({
    required int alarmId,
    required DateTime triggerAt,
    required String title,
    required String body,
    String? payload,
    String scope = 'default',
  }) async {
    await init();
    if (!isAvailable) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'scheduleAlarm',
        <String, dynamic>{
          'id': alarmId,
          'title': title,
          'body': body,
          'triggerAtEpoch': triggerAt.millisecondsSinceEpoch,
          if (payload != null) 'payload': payload,
          'scope': scope,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> scheduleOneShotAlarm({
    required int alarmId,
    required Duration delay,
    required String title,
    required String body,
    String? payload,
    String scope = 'one_shot',
    bool exact = true,
    bool wakeup = true,
  }) {
    return scheduleAlarm(
      alarmId: alarmId,
      triggerAt: DateTime.now().add(delay),
      title: title,
      body: body,
      payload: payload,
      scope: scope,
    );
  }

  Future<int> replaceScopedAlarms({
    required String scope,
    required List<NativeAlarmEntry> alarms,
  }) async {
    await init();
    if (!isAvailable) return 0;
    try {
      final count = await _channel.invokeMethod<int>(
        'replaceScopedAlarms',
        <String, dynamic>{
          'scope': scope,
          'alarms': alarms.map((e) => e.toMap()).toList(),
        },
      );
      return count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<List<NativeAlarmEntry>> getScheduledAlarms() async {
    await init();
    if (!isAvailable) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getScheduledAlarms');
      if (raw == null) return const [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(NativeAlarmEntry.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<bool> cancelAlarm(int alarmId) async {
    await init();
    if (!isAvailable) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'cancelAlarm',
        <String, dynamic>{'id': alarmId},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelAllAlarms() async {
    await init();
    if (!isAvailable) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('cancelAllAlarms');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopActiveAlarm() async {
    await init();
    if (!isAvailable) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('stopActiveAlarm');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canScheduleExactAlarms() async {
    await init();
    if (!isAvailable) return true;
    try {
      final ok = await _channel.invokeMethod<bool>('canScheduleExactAlarms');
      return ok ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> openExactAlarmSettings() async {
    await init();
    if (!isAvailable) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('openExactAlarmSettings');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canUseFullScreenIntent() async {
    await init();
    if (!isAvailable) return true;
    try {
      final ok = await _channel.invokeMethod<bool>('canUseFullScreenIntent');
      return ok ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> openFullScreenIntentSettings() async {
    await init();
    if (!isAvailable) return false;
    try {
      final ok =
          await _channel.invokeMethod<bool>('openFullScreenIntentSettings');
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
