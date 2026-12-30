import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

Future<void> showReminderDiagnosticsSheet({
  required BuildContext context,
  required NotificationService? notificationService,
  required Future<void> Function() onSyncAllReminders,
}) async {
  await UiBottomSheet(
    context,
    title: AppStrings.remindersDiagnosticsTitle,
    description: AppStrings.remindersDiagnosticsDesc,
    showClose: true,
    content: _ReminderDiagnosticsContent(
      notificationService: notificationService,
      onSyncAllReminders: onSyncAllReminders,
    ),
  ).show<void>();
}

class _ReminderDiagnosticsContent extends StatefulWidget {
  final NotificationService? notificationService;
  final Future<void> Function() onSyncAllReminders;

  const _ReminderDiagnosticsContent({
    required this.notificationService,
    required this.onSyncAllReminders,
  });

  @override
  State<_ReminderDiagnosticsContent> createState() =>
      _ReminderDiagnosticsContentState();
}

class _ReminderDiagnosticsContentState
    extends State<_ReminderDiagnosticsContent> {
  bool _isLoading = true;
  bool _isBusy = false;
  ReminderPermissionStatus _status = const ReminderPermissionStatus(
    notificationsEnabled: false,
    exactAlarmsAllowed: false,
    pendingCount: 0,
  );
  List<PendingNotificationRequest> _pending = const [];

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    final service = widget.notificationService;
    if (service == null) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }
    final status = await service.refreshStatus();
    final pending = await service.getPendingReminders();
    if (!mounted) return;
    setState(() {
      _status = status;
      _pending = pending;
      _isLoading = false;
    });
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _requestNotificationPermission() async {
    final service = widget.notificationService;
    if (service == null) return;
    await _runBusy(() async {
      final granted = await service.requestPermissionsIfNeeded();
      await _loadDiagnostics();
      if (!granted && mounted) {
        await service.openAppNotificationSettings();
      }
    });
  }

  Future<void> _requestExactAlarmPermission() async {
    final service = widget.notificationService;
    if (service == null) return;
    await _runBusy(() async {
      await service.requestExactAlarmsPermission();
      await _loadDiagnostics();
    });
  }

  Future<void> _syncAll() async {
    await _runBusy(() async {
      await widget.onSyncAllReminders();
      await _loadDiagnostics();
      UiSnackBar.showSuccess(AppStrings.reminderSyncAllSuccess, delay: 120);
    });
  }

  Future<void> _sendTestInstant() async {
    final service = widget.notificationService;
    if (service == null) return;
    await _runBusy(() async {
      final ok = await service.showInstantNotification(
        id: NotificationService.testInstantNotificationId,
        title: 'تست اعلان حسابداری شخصی',
        body: 'نمایش اعلان‌های یادآوری روی دستگاه شما فعال است.',
        payload: 'test_alarm',
      );
      await _loadDiagnostics();
      if (ok) {
        UiSnackBar.showSuccess(AppStrings.reminderTestInstantSent, delay: 120);
      } else {
        UiSnackBar.showFailure(
          'امکان نمایش اعلان وجود ندارد؛ مجوز اعلان‌ها را بررسی کنید.',
          delay: 120,
        );
      }
    });
  }

  Future<void> _scheduleTestAlarm() async {
    final service = widget.notificationService;
    if (service == null) return;
    await _runBusy(() async {
      final ok = await service.scheduleTestAlarm(delaySeconds: 10);
      await _loadDiagnostics();
      if (ok) {
        UiSnackBar.showSuccess(
          AppStrings.reminderTestAlarmScheduledSuccess,
          delay: 120,
        );
      } else {
        UiSnackBar.showFailure(
          'ثبت آلارم آزمایشی با خطا مواجه شد؛ مجوزهای سیستم را بررسی کنید.',
          delay: 120,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 24),
        child: Center(child: UiLoading.medium()),
      );
    }

    final syncError = widget.notificationService?.lastSyncError.value;
    final countFa = JalaliDateUtils.toPersianDigits('${_pending.length}');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiCard(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PermissionStatusRow(
                  label: AppStrings.reminderNotificationPermissionLabel,
                  granted: _status.notificationsEnabled,
                  grantedText: AppStrings.reminderStatusGranted,
                  deniedText: AppStrings.reminderStatusDenied,
                  actionLabel: _status.notificationsEnabled
                      ? AppStrings.reminderOpenSettingsAction
                      : AppStrings.reminderGrantPermissionAction,
                  onAction: _isBusy
                      ? null
                      : (_status.notificationsEnabled
                          ? () => widget.notificationService
                              ?.openAppNotificationSettings()
                          : _requestNotificationPermission),
                ),
                const UiSpace.vertical(space: Space.s10),
                Divider(height: 1, color: BorderColor.first),
                const UiSpace.vertical(space: Space.s10),
                _PermissionStatusRow(
                  label: AppStrings.reminderExactAlarmPermissionLabel,
                  granted: _status.exactAlarmsAllowed,
                  grantedText: AppStrings.reminderStatusExact,
                  deniedText: AppStrings.reminderStatusInexact,
                  actionLabel: AppStrings.reminderGrantPermissionAction,
                  onAction: _isBusy || _status.exactAlarmsAllowed
                      ? null
                      : _requestExactAlarmPermission,
                ),
                if (widget.notificationService != null &&
                    !(widget.notificationService!.fullScreenIntentGranted
                        .value)) ...[
                  const UiSpace.vertical(space: Space.s10),
                  Divider(height: 1, color: BorderColor.first),
                  const UiSpace.vertical(space: Space.s10),
                  _PermissionStatusRow(
                    label: 'نمایش تمام‌صفحه روی قفل صفحه',
                    granted: false,
                    grantedText: AppStrings.reminderStatusGranted,
                    deniedText: 'نیاز به مجوز',
                    actionLabel: AppStrings.reminderOpenSettingsAction,
                    onAction: _isBusy
                        ? null
                        : () => widget.notificationService
                            ?.openFullScreenIntentSettings(),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (syncError != null && syncError.trim().isNotEmpty) ...[
          const UiSpace.vertical(space: Space.s10),
          UiMessageBox.ghost(
            type: MessageBoxType.warning,
            title: 'گزارش زمان‌بندی سیستم',
            content: syncError,
          ),
        ],
        const UiSpace.vertical(space: Space.s12),
        UiFilledButton.icon(
          expanded: true,
          onPressed: _isBusy ? null : _syncAll,
          icon: const Icon(Icons.sync_rounded, size: 18),
          label: UiText.t5(
            text: AppStrings.reminderSyncAllAction,
            color: ContentColor.onPrimary,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
        const UiSpace.vertical(space: Space.s8),
        UiOutlinedButton.icon(
          expanded: true,
          onPressed: _isBusy ? null : _sendTestInstant,
          icon: Icon(
            Icons.notifications_active_outlined,
            size: 16,
            color: IconColor.primary,
          ),
          label: UiText.caption(
            text: AppStrings.reminderTestInstantAction,
            color: ContentColor.primary,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
        const UiSpace.vertical(space: Space.s8),
        UiOutlinedButton.icon(
          expanded: true,
          onPressed: _isBusy ? null : _scheduleTestAlarm,
          icon: Icon(
            Icons.alarm_on_outlined,
            size: 16,
            color: IconColor.primary,
          ),
          label: UiText.caption(
            text: AppStrings.reminderTestAlarm10sAction,
            color: ContentColor.primary,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
        const UiSpace.vertical(space: Space.s12),
        Row(
          children: [
            Expanded(
              child: UiText.t5(
                text: AppStrings.reminderPendingQueueTitle,
                color: ContentColor.first,
                maxLines: 1,
                textOverflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: BgColor.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: UiText.caption(
                text: '$countFa مورد',
                color: ContentColor.primary,
              ),
            ),
          ],
        ),
        const UiSpace.vertical(space: Space.s8),
        if (_pending.isEmpty)
          Container(
            padding: const EdgeInsetsDirectional.all(12),
            decoration: BoxDecoration(
              color: BgColor.third,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BorderColor.first),
            ),
            child: UiText.caption(
              text: AppStrings.reminderNoPendingQueue,
              color: ContentColor.second,
            ),
          )
        else
          ..._pending.take(5).map(
                (req) => Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(10),
                    decoration: BoxDecoration(
                      color: BgColor.third,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: BorderColor.first),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiText.t6(
                          text: req.title ?? 'یادآور #${req.id}',
                          color: ContentColor.first,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                        if ((req.body ?? '').trim().isNotEmpty) ...[
                          const UiSpace.vertical(space: Space.s4),
                          UiText.caption(
                            text: req.body!,
                            color: ContentColor.second,
                            maxLines: 2,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
        const UiSpace.vertical(space: Space.s10),
        const UiMessageBox.ghost(
          type: MessageBoxType.info,
          title: 'نکته گوشی‌های شیائومی، سامسونگ و هوآوی',
          content:
              'برای آن‌که آلارم‌ها در پس‌زمینه توسط سیستم متوقف نشوند، در تنظیمات گوشی گزینه باتری برنامه را روی «بدون محدودیت» قرار دهید.',
        ),
      ],
    );
  }
}

class _PermissionStatusRow extends StatelessWidget {
  final String label;
  final bool granted;
  final String grantedText;
  final String deniedText;
  final String actionLabel;
  final VoidCallback? onAction;

  const _PermissionStatusRow({
    required this.label,
    required this.granted,
    required this.grantedText,
    required this.deniedText,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              granted ? Icons.check_circle_outline : Icons.error_outline_rounded,
              size: 20,
              color: granted ? IconColor.success : IconColor.warning,
            ),
            const UiSpace.horizontal(space: Space.s8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UiText.t6(
                    text: label,
                    color: ContentColor.first,
                    maxLines: 2,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                  const UiSpace.vertical(space: Space.s2),
                  UiText.caption(
                    text: granted ? grantedText : deniedText,
                    color: granted ? ContentColor.success : ContentColor.warning,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (onAction != null) ...[
          const UiSpace.vertical(space: Space.s6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: UiTextButton(
              size: UiSize.small,
              fitContent: true,
              onPressed: onAction,
              child: UiText.caption(
                text: actionLabel,
                color: ContentColor.primary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
