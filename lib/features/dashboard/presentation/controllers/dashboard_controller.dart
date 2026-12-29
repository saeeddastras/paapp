import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/dashboard/domain/entities/dashboard_summary_entity.dart';
import 'package:paapp/features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import 'package:paapp/features/installments/domain/usecases/sync_installment_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/recurring_bills/domain/usecases/sync_bill_reminders_usecase.dart';
import 'package:paapp/features/sms_sync/presentation/services/sms_balance_sync_service.dart';

class DashboardController extends GetxController {
  final GetDashboardSummaryUseCase _getDashboardSummaryUseCase;
  final ThemeService _themeService;
  final PrivacyService? _privacyService;
  final SmsBalanceSyncService? _smsBalanceSyncService;
  final NotificationService? _notificationService;

  DashboardController({
    required GetDashboardSummaryUseCase getDashboardSummaryUseCase,
    required ThemeService themeService,
    PrivacyService? privacyService,
    SmsBalanceSyncService? smsBalanceSyncService,
    NotificationService? notificationService,
  })  : _getDashboardSummaryUseCase = getDashboardSummaryUseCase,
        _themeService = themeService,
        _privacyService = privacyService,
        _smsBalanceSyncService = smsBalanceSyncService,
        _notificationService = notificationService;

  final Rx<DashboardSummaryEntity> summary =
      const DashboardSummaryEntity.empty().obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncingSms = false.obs;
  final RxBool _localPrivacyMode = false.obs;
  final RxnString errorMessage = RxnString();

  Worker? _smsSyncWorker;

  bool get isDarkMode => _themeService.isDarkMode.value;

  bool get isPrivacyMode =>
      _privacyService?.isPrivacyMode.value ?? _localPrivacyMode.value;

  bool get canSyncSms => _smsBalanceSyncService != null;

  bool get notificationsGranted =>
      _notificationService?.notificationsGranted.value ?? true;

  bool get exactAlarmsGranted =>
      _notificationService?.exactAlarmsGranted.value ?? true;

  int get pendingRemindersCount =>
      _notificationService?.pendingRemindersCount.value ?? 0;

  bool get hasReminderAttention =>
      _notificationService != null &&
      (!notificationsGranted || !exactAlarmsGranted);

  NotificationService? get notificationService => _notificationService;

  void toggleTheme() => _themeService.toggleTheme();

  void togglePrivacyMode() {
    if (_privacyService != null) {
      _privacyService.togglePrivacyMode();
    } else {
      _localPrivacyMode.value = !_localPrivacyMode.value;
    }
  }

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    if (_localPrivacyMode.value) {
      return withCurrency ? '•••••• تومان' : '••••••';
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  @override
  void onInit() {
    super.onInit();
    if (_smsBalanceSyncService != null) {
      _smsSyncWorker = ever<int>(
        _smsBalanceSyncService.syncRevision,
        (_) => loadSummary(),
      );
    }
    if (_notificationService != null) {
      unawaited(
        _notificationService.requestPermissionsIfNeeded(
          onlyOncePerSession: true,
        ),
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_notificationService.handleLaunchNotificationIfNeeded());
      });
    }
    loadSummary();
  }

  @override
  void onClose() {
    _smsSyncWorker?.dispose();
    super.onClose();
  }

  Future<void> loadSummary({bool syncSmsFirst = false}) async {
    isLoading.value = true;
    errorMessage.value = null;

    if (syncSmsFirst && _smsBalanceSyncService != null) {
      await _smsBalanceSyncService.syncSilently(force: true);
    }

    final result = await _getDashboardSummaryUseCase();
    switch (result) {
      case Success(:final data):
        summary.value = data;
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  Future<bool> syncAccountsFromSms() async {
    final service = _smsBalanceSyncService;
    if (service == null || isSyncingSms.value) return false;
    isSyncingSms.value = true;
    try {
      final result = await service.updateAccountsFromSms();
      await loadSummary();
      return result != null;
    } finally {
      isSyncingSms.value = false;
    }
  }

  Future<void> syncAllReminders() async {
    await _notificationService?.requestPermissionsIfNeeded();
    if (Get.isRegistered<SyncInstallmentRemindersUseCase>()) {
      await Get.find<SyncInstallmentRemindersUseCase>().call();
    }
    if (Get.isRegistered<SyncBillRemindersUseCase>()) {
      await Get.find<SyncBillRemindersUseCase>().call();
    }
    if (Get.isRegistered<SyncChequeRemindersUseCase>()) {
      await Get.find<SyncChequeRemindersUseCase>().call();
    }
    if (Get.isRegistered<SyncPersonRemindersUseCase>()) {
      await Get.find<SyncPersonRemindersUseCase>().call();
    }
    await _notificationService?.refreshStatus();
  }
}
