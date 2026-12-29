import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/cheques/data/repositories/cheque_reminder_scheduler_impl.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/installments/data/repositories/reminder_scheduler_impl.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_plan_summary_entity.dart';
import 'package:paapp/features/recurring_bills/data/repositories/bill_reminder_scheduler_impl.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_summary_entity.dart';
import 'package:timezone/timezone.dart' as tz;

class _FakeScheduledEntry {
  final int id;
  final String title;
  final String body;
  final tz.TZDateTime scheduledDate;
  final AndroidScheduleMode mode;
  final String? payload;

  _FakeScheduledEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledDate,
    required this.mode,
    required this.payload,
  });
}

class _FakeNotificationAdapter implements NotificationPluginAdapter {
  bool notificationsEnabled = true;
  bool exactAlarmsAllowed = true;
  bool throwOnExactSchedule = false;
  int scheduleDelayMs = 0;

  final Map<int, _FakeScheduledEntry> pending = {};
  final List<int> instantShownIds = [];
  final List<AndroidNotificationChannel> createdChannels = [];

  @override
  Future<bool> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async => true;

  @override
  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {
    createdChannels.add(channel);
  }

  @override
  Future<NotificationAppLaunchDetails?> getNotificationAppLaunchDetails() async =>
      null;

  @override
  Future<bool?> requestAndroidNotificationsPermission() async =>
      notificationsEnabled;

  @override
  Future<bool?> requestAndroidExactAlarmsPermission() async =>
      exactAlarmsAllowed;

  @override
  Future<bool?> areAndroidNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<bool?> canAndroidScheduleExactNotifications() async =>
      exactAlarmsAllowed;

  @override
  Future<bool?> openAndroidNotificationSettings() async => true;

  @override
  Future<bool?> requestIosPermissions() async => notificationsEnabled;

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {
    instantShownIds.add(id);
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
  }) async {
    if (scheduleDelayMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: scheduleDelayMs));
    }
    if (throwOnExactSchedule &&
        androidScheduleMode == AndroidScheduleMode.exactAllowWhileIdle) {
      throw PlatformException(
        code: 'exact_alarms_not_permitted',
        message: 'Exact alarms not permitted',
      );
    }
    pending[id] = _FakeScheduledEntry(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      mode: androidScheduleMode,
      payload: payload,
    );
  }

  @override
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async {
    if (scheduleDelayMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: scheduleDelayMs));
    }
    return pending.values
        .map((e) => PendingNotificationRequest(e.id, e.title, e.body, e.payload))
        .toList();
  }

  @override
  Future<void> cancel({required int id}) async {
    pending.remove(id);
  }

  @override
  Future<void> cancelAll() async {
    pending.clear();
  }
}

void main() {
  group('NotificationService.resolveReminderScheduleTime', () {
    test('keeps future time on same day unchanged', () {
      final now = DateTime(2026, 6, 15, 8, 30);
      final target = DateTime(2026, 6, 15, 9, 0);
      expect(
        NotificationService.resolveReminderScheduleTime(target, now: now),
        target,
      );
    });

    test('moves missed morning slot on same day to deterministic catch-up hour', () {
      final target = DateTime(2026, 6, 15, 9, 15);

      expect(
        NotificationService.resolveReminderScheduleTime(
          target,
          now: DateTime(2026, 6, 15, 11, 45),
        ),
        DateTime(2026, 6, 15, 15, 15),
      );
      expect(
        NotificationService.resolveReminderScheduleTime(
          target,
          now: DateTime(2026, 6, 15, 16, 0),
        ),
        DateTime(2026, 6, 15, 18, 15),
      );
      expect(
        NotificationService.resolveReminderScheduleTime(
          target,
          now: DateTime(2026, 6, 15, 19, 30),
        ),
        DateTime(2026, 6, 15, 21, 15),
      );
      expect(
        NotificationService.resolveReminderScheduleTime(
          target,
          now: DateTime(2026, 6, 15, 21, 30),
        ),
        isNull,
      );
    });

    test('returns null for previous calendar days', () {
      final now = DateTime(2026, 6, 15, 10, 0);
      final yesterday = DateTime(2026, 6, 14, 9, 0);
      expect(
        NotificationService.resolveReminderScheduleTime(yesterday, now: now),
        isNull,
      );
    });
  });

  group('NotificationService scheduling, concurrency & fallbacks', () {
    test('serializes concurrent syncScopedRollingWindowReminders calls without wiping other scopes', () async {
      final adapter = _FakeNotificationAdapter()..scheduleDelayMs = 15;
      final service = NotificationService(adapter: adapter);
      await service.init();

      final soon = DateTime.now().add(const Duration(days: 2));
      final futureInstallment = ScheduledReminderPayload(
        notificationId: 103,
        title: 'قسط مسکن',
        body: '۳ روز تا سررسید',
        scheduledLocalDateTime: soon,
        payload: 'installment_plan:1',
      );
      final futureBill = ScheduledReminderPayload(
        notificationId: 1000000102,
        title: 'اجاره خانه',
        body: '۲ روز تا سررسید',
        scheduledLocalDateTime: soon.add(const Duration(hours: 1)),
        payload: 'recurring_bill:1',
      );
      final futureCheque = ScheduledReminderPayload(
        notificationId: 2000000010,
        title: 'چک ملت',
        body: '۳ روز تا سررسید چک',
        scheduledLocalDateTime: soon.add(const Duration(hours: 2)),
        payload: 'cheque:1',
      );

      // Fire all 3 syncs concurrently (same as IndexedStack startup)
      await Future.wait([
        service.syncScopedRollingWindowReminders(
          ownsId: (id) => id >= 0 && id < 1000000000,
          reminders: [futureInstallment],
        ),
        service.syncScopedRollingWindowReminders(
          ownsId: (id) => id >= 1000000000 && id < 2000000000,
          reminders: [futureBill],
        ),
        service.syncScopedRollingWindowReminders(
          ownsId: (id) => id >= 2000000000 && id < 2100000000,
          reminders: [futureCheque],
        ),
      ]);

      expect(adapter.pending.keys, containsAll([103, 1000000102, 2000000010]));
      expect(service.pendingRemindersCount.value, 3);
    });

    test('filters out past and beyond-45-day reminders', () async {
      final adapter = _FakeNotificationAdapter();
      final service = NotificationService(adapter: adapter);
      await service.init();

      final now = DateTime.now();
      await service.syncScopedRollingWindowReminders(
        ownsId: (id) => id >= 0 && id < 1000,
        reminders: [
          ScheduledReminderPayload(
            notificationId: 1,
            title: 'گذشته',
            body: 'گذشته',
            scheduledLocalDateTime: now.subtract(const Duration(minutes: 5)),
          ),
          ScheduledReminderPayload(
            notificationId: 2,
            title: 'معتبر',
            body: 'داخل پنجره ۴۵ روزه',
            scheduledLocalDateTime: now.add(const Duration(days: 10)),
          ),
          ScheduledReminderPayload(
            notificationId: 3,
            title: 'خیلی دور',
            body: 'خارج از ۴۵ روز',
            scheduledLocalDateTime: now.add(const Duration(days: 50)),
          ),
        ],
      );

      expect(adapter.pending.keys, [2]);
    });

    test('falls back per-item to inexactAllowWhileIdle if exact scheduling throws', () async {
      final adapter = _FakeNotificationAdapter()
        ..exactAlarmsAllowed = true
        ..throwOnExactSchedule = true;
      final service = NotificationService(adapter: adapter);
      await service.init();

      await service.syncScopedRollingWindowReminders(
        ownsId: (id) => id == 55,
        reminders: [
          ScheduledReminderPayload(
            notificationId: 55,
            title: 'تست',
            body: 'بدنه',
            scheduledLocalDateTime: DateTime.now().add(const Duration(days: 1)),
          ),
        ],
      );

      expect(adapter.pending[55], isNotNull);
      expect(
        adapter.pending[55]!.mode,
        AndroidScheduleMode.inexactAllowWhileIdle,
      );
      expect(service.lastSyncError.value, isNull);
    });

    test('scheduleTestAlarm registers test notification inside pending queue', () async {
      final adapter = _FakeNotificationAdapter();
      final service = NotificationService(adapter: adapter);
      await service.init();

      final ok = await service.scheduleTestAlarm(delaySeconds: 10);
      expect(ok, isTrue);
      expect(
        adapter.pending.containsKey(NotificationService.testAlarmNotificationId),
        isTrue,
      );
      expect(service.pendingRemindersCount.value, 1);
    });

    test('all 3 feature schedulers sync cleanly into disjoint ID namespaces', () async {
      final adapter = _FakeNotificationAdapter();
      final service = NotificationService(adapter: adapter);
      await service.init();

      final dueIn5Days = JalaliDateUtils.epochFromJalali(
        Jalali.fromDateTime(DateTime.now().add(const Duration(days: 5))),
      );

      final instScheduler = ReminderSchedulerImpl(service);
      final billScheduler = BillReminderSchedulerImpl(service);
      final chequeScheduler = ChequeReminderSchedulerImpl(service);

      final plan = InstallmentPlanEntity(
        id: 1,
        category: InstallmentCategory.bankLoan,
        subType: InstallmentSubType.bankGeneral,
        paymentMethod: InstallmentPaymentMethod.autoDebit,
        title: 'وام تست',
        providerName: 'بانک ملت',
        totalAmount: 10000000,
        totalCount: 1,
        reminderDays: const [3, 0],
        createdAt: dueIn5Days,
      );
      final inst = InstallmentEntity(
        id: 2,
        planId: 1,
        installmentNumber: 1,
        amount: 10000000,
        dueDate: dueIn5Days,
      );

      final bill = RecurringBillEntity(
        id: 1,
        title: 'اینترنت',
        billKind: RecurringBillKind.subscription,
        defaultAmount: 500000,
        billingCycle: BillingCycle.monthly,
        dueDayOfMonth: 15,
        startDate: dueIn5Days,
        reminderDays: const [2, 0],
        createdAt: dueIn5Days,
      );
      final occ = BillOccurrenceEntity(
        id: 3,
        billId: 1,
        periodKey: '1405-10',
        dueDate: dueIn5Days,
        expectedAmount: 500000,
      );

      final cheque = ChequeEntity(
        id: 4,
        type: ChequeType.issued,
        amount: 20000000,
        dueDate: dueIn5Days,
        bankName: 'بانک ملی',
      );

      await Future.wait([
        instScheduler.syncInstallmentReminders([
          InstallmentPlanSummaryEntity(plan: plan, installments: [inst]),
        ]),
        billScheduler.syncBillReminders([
          RecurringBillSummaryEntity(bill: bill, occurrences: [occ]),
        ]),
        chequeScheduler.syncChequeReminders([cheque]),
      ]);

      // Installments: 200, 203
      expect(adapter.pending.containsKey(200), isTrue);
      expect(adapter.pending.containsKey(203), isTrue);
      // Bills: 1000000300, 1000000302
      expect(adapter.pending.containsKey(1000000300), isTrue);
      expect(adapter.pending.containsKey(1000000302), isTrue);
      // Cheques: 2000000040, 2000000041, 2000000042
      expect(adapter.pending.containsKey(2000000040), isTrue);
      expect(adapter.pending.containsKey(2000000041), isTrue);
      expect(adapter.pending.containsKey(2000000042), isTrue);
    });
  });
}
