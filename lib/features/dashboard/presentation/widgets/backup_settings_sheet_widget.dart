import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/backup_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_button_state.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';

Future<void> showBackupSettingsSheet({
  required BuildContext context,
  required BackupService? backupService,
  Future<void> Function()? onAfterRestore,
}) async {
  await UiBottomSheet(
    context,
    title: AppStrings.backupSheetTitle,
    description: AppStrings.backupSheetDesc,
    showClose: true,
    content: _BackupSettingsContent(
      backupService: backupService,
      onAfterRestore: onAfterRestore,
    ),
  ).show<void>();
}

class _BackupSettingsContent extends StatefulWidget {
  final BackupService? backupService;
  final Future<void> Function()? onAfterRestore;

  const _BackupSettingsContent({
    required this.backupService,
    this.onAfterRestore,
  });

  @override
  State<_BackupSettingsContent> createState() => _BackupSettingsContentState();
}

class _BackupSettingsContentState extends State<_BackupSettingsContent> {
  bool _isLoading = true;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final service = widget.backupService;
    if (service != null) {
      await service.refreshStatus();
      await service.listBackups();
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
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

  Future<void> _toggleAutoBackup(bool enabled) async {
    final service = widget.backupService;
    if (service == null) return;
    await _runBusy(() async {
      final res = await service.setAutoBackupConfig(
        enabled: enabled,
        hour: BackupService.defaultBackupHour,
        minute: BackupService.defaultBackupMinute,
      );
      switch (res) {
        case Success():
          UiSnackBar.showSuccess(
            enabled
                ? 'پشتیبان‌گیری خودکار ساعت ۲۳:۳۰ فعال شد.'
                : 'پشتیبان‌گیری خودکار متوقف شد.',
            delay: 140,
          );
        case Err(:final failure):
          UiSnackBar.showFailure(failure.message, delay: 140);
      }
    });
  }

  Future<void> _runManualBackup() async {
    final service = widget.backupService;
    if (service == null) return;
    await _runBusy(() async {
      final res = await service.runBackupNow();
      switch (res) {
        case Success(:final data):
          UiSnackBar.showSuccess(
            '${AppStrings.backupSuccessMessage}\n${data.fileName}',
            delay: 140,
          );
        case Err(:final failure):
          UiSnackBar.showFailure(failure.message, delay: 140);
      }
    });
  }

  Future<void> _shareBackup(BackupFileEntry entry) async {
    final service = widget.backupService;
    if (service == null) return;
    await _runBusy(() async {
      final file = await service.prepareShareFile(entry);
      if (file == null) {
        UiSnackBar.showFailure('آماده‌سازی فایل برای اشتراک‌گذاری ناموفق بود.');
        return;
      }
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/zip', name: entry.fileName)],
        text: 'نسخه پشتیبان حسابداری شخصی (PAAPP)',
      );
    });
  }

  Future<void> _pickAndRestore() async {
    final service = widget.backupService;
    if (service == null) return;
    await _runBusy(() async {
      final picked = await service.pickBackupFileForRestore();
      if (picked == null || !mounted) return;
      await _confirmAndRestoreFile(picked.file, picked.fileName);
    });
  }

  Future<void> _restoreEntry(BackupFileEntry entry) async {
    final service = widget.backupService;
    if (service == null) return;
    await _runBusy(() async {
      final file = await service.prepareShareFile(entry);
      if (file == null || !mounted) {
        UiSnackBar.showFailure('خواندن فایل بکاپ ناموفق بود.');
        return;
      }
      await _confirmAndRestoreFile(file, entry.fileName);
    });
  }

  Future<void> _confirmAndRestoreFile(File file, String displayName) async {
    final service = widget.backupService;
    if (service == null || !mounted) return;

    final validation = await service.validateBackupZip(file);
    final info = switch (validation) {
      Success(:final data) => data,
      Err(:final failure) => () {
          UiSnackBar.showFailure(failure.message);
          return null;
        }(),
    };
    if (info == null || !mounted) return;

    final receiptsFa = CurrencyFormatter.toPersianDigits('${info.receiptsCount}');
    final dateText = info.createdAtEpoch != null && info.createdAtEpoch! > 0
        ? _formatDateTime(info.createdAtEpoch!)
        : 'نامشخص';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.backupRestoreConfirmTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text:
              'فایل «$displayName» (تاریخ: $dateText، تعداد رسیدها: $receiptsFa) جایگزین تمام اطلاعات فعلی اپ می‌شود. ادامه می‌دهید؟',
          color: ContentColor.second,
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: UiOutlinedButton(
                  size: UiSize.medium,
                  fitContent: true,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: UiText.t4(
                    text: AppStrings.cancel,
                    color: ContentColor.primary,
                    maxLines: 1,
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiFilledButton(
                  size: UiSize.medium,
                  fitContent: true,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: UiText.t4(
                    text: AppStrings.confirm,
                    color: ContentColor.onPrimary,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final restoreRes = await service.restoreFromZipFile(file);
    switch (restoreRes) {
      case Success():
        if (widget.onAfterRestore != null) {
          await widget.onAfterRestore!();
        }
        UiSnackBar.showSuccess(AppStrings.backupRestoreSuccess, delay: 180);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message, delay: 180);
    }
  }

  Future<void> _deleteEntry(BackupFileEntry entry) async {
    final service = widget.backupService;
    if (service == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BgColor.second,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: UiText.t3(
          text: AppStrings.backupDeleteConfirmTitle,
          color: ContentColor.first,
        ),
        content: UiText.subtitle(
          text: '${AppStrings.backupDeleteConfirmMessage}\n${entry.fileName}',
          color: ContentColor.second,
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: UiOutlinedButton(
                  size: UiSize.medium,
                  fitContent: true,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: UiText.t4(
                    text: AppStrings.cancel,
                    color: ContentColor.primary,
                    maxLines: 1,
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiFilledButton(
                  size: UiSize.medium,
                  fitContent: true,
                  backgroundColor: BgColor.danger,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: UiText.t4(
                    text: AppStrings.delete,
                    color: ContentColor.onDanger,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _runBusy(() async {
      final ok = await service.deleteBackup(entry);
      if (!ok) {
        UiSnackBar.showFailure('حذف فایل ناموفق بود.');
      }
    });
  }

  String _formatDateTime(int epochMillis) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMillis);
    final date = JalaliDateUtils.formatEpoch(epochMillis);
    final hh = CurrencyFormatter.toPersianDigits(
      dt.hour.toString().padLeft(2, '0'),
    );
    final mm = CurrencyFormatter.toPersianDigits(
      dt.minute.toString().padLeft(2, '0'),
    );
    return '$date • $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.backupService;
    if (service == null) {
      return UiMessageBox.ghost(
        type: MessageBoxType.warning,
        title: AppStrings.backupSheetTitle,
        content: AppStrings.backupNotSupportedHint,
      );
    }

    if (_isLoading) {
      return Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Center(child: UiLoading.medium()),
      );
    }

    return Obx(() {
      final info = service.status.value;
      final list = service.backups;
      final nativeOk = service.isNativeSupported.value;
      final busy = _isBusy || service.isWorking.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!nativeOk) ...[
            UiMessageBox.ghost(
              type: MessageBoxType.info,
              title: AppStrings.backupAutoTitle,
              content: AppStrings.backupNotSupportedHint,
            ),
            const UiSpace.vertical(space: Space.s10),
          ],
          UiCard.medium(
            color: BgColor.third,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: info.enabled
                            ? BgColor.successLight
                            : BgColor.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 20,
                        color: info.enabled
                            ? IconColor.success
                            : IconColor.primary,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiText.t4(
                            text: AppStrings.backupAutoTitle,
                            color: ContentColor.first,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                          UiText.tiny(
                            text: AppStrings.backupAutoSubtitle,
                            color: ContentColor.second,
                            maxLines: 2,
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: info.enabled,
                      activeTrackColor: BgColor.primary,
                      onChanged: (!nativeOk || busy) ? null : _toggleAutoBackup,
                    ),
                  ],
                ),
                const UiSpace.vertical(space: Space.s10),
                Divider(height: 1, color: BorderColor.divider),
                const UiSpace.vertical(space: Space.s8),
                _MetaRowWidget(
                  label: AppStrings.backupLastSuccessLabel,
                  value: info.hasLastBackup
                      ? '${_formatDateTime(info.lastBackupEpoch)} (${CurrencyFormatter.toPersianDigits(BackupService.formatSize(info.lastBackupSizeBytes))})'
                      : 'ثبت نشده',
                ),
                const UiSpace.vertical(space: Space.s6),
                _MetaRowWidget(
                  label: AppStrings.backupNextScheduleLabel,
                  value: info.enabled && info.nextAlarmEpoch > 0
                      ? _formatDateTime(info.nextAlarmEpoch)
                      : 'غیرفعال',
                ),
                const UiSpace.vertical(space: Space.s6),
                _MetaRowWidget(
                  label: AppStrings.backupLocationLabel,
                  value: info.locationLabel,
                ),
                if (info.hasError) ...[
                  const UiSpace.vertical(space: Space.s8),
                  Container(
                    padding: const EdgeInsetsDirectional.all(8),
                    decoration: BoxDecoration(
                      color: BgColor.dangerLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: UiText.caption(
                      text: 'آخرین خطا: ${info.lastBackupError}',
                      color: ContentColor.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (nativeOk && info.enabled && !info.exactAlarmsAllowed) ...[
            const UiSpace.vertical(space: Space.s8),
            _WarningActionBannerWidget(
              title: AppStrings.backupExactAlarmWarningTitle,
              desc: AppStrings.backupExactAlarmWarningDesc,
              actionLabel: 'فعال‌سازی',
              onTap: () async {
                await service.openExactAlarmSettings();
                await service.refreshStatus();
              },
            ),
          ],
          if (nativeOk &&
              info.enabled &&
              !info.ignoringBatteryOptimizations) ...[
            const UiSpace.vertical(space: Space.s8),
            _WarningActionBannerWidget(
              title: AppStrings.backupBatteryWarningTitle,
              desc: AppStrings.backupBatteryWarningDesc,
              actionLabel: 'تنظیمات',
              onTap: () async {
                await service.openBatteryOptimizationSettings();
                await service.refreshStatus();
              },
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          Row(
            children: [
              Expanded(
                child: UiFilledButton.icon(
                  size: UiSize.medium,
                  expanded: true,
                  state: busy ? UiButtonState.loading : UiButtonState.none,
                  onPressed: busy ? null : _runManualBackup,
                  icon: const Icon(Icons.backup_rounded, size: 18),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: UiText.t5(
                      text: AppStrings.backupNowAction,
                      color: ContentColor.onPrimary,
                    ),
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiOutlinedButton.icon(
                  size: UiSize.medium,
                  expanded: true,
                  onPressed: (busy || !nativeOk) ? null : _pickAndRestore,
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: UiText.t5(
                      text: AppStrings.backupRestoreAction,
                      color: ContentColor.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s16),
          Row(
            children: [
              Expanded(
                child: UiText.t5(
                  text: AppStrings.backupSavedListTitle,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: BgColor.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: UiText.caption(
                  text:
                      '${CurrencyFormatter.toPersianDigits('${list.length}')} از ${CurrencyFormatter.toPersianDigits('${info.maxRetained}')}',
                  color: ContentColor.primary,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          if (list.isEmpty)
            Container(
              padding: const EdgeInsetsDirectional.all(12),
              decoration: BoxDecoration(
                color: BgColor.third,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: BorderColor.first),
              ),
              child: UiText.caption(
                text: AppStrings.backupNoSavedFiles,
                color: ContentColor.second,
              ),
            )
          else
            ...list.take(10).map(
                  (entry) => Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsetsDirectional.all(10),
                      decoration: BoxDecoration(
                        color: BgColor.third,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: BorderColor.first),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.folder_zip_outlined,
                            size: 20,
                            color: IconColor.primary,
                          ),
                          const UiSpace.horizontal(space: Space.s8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                UiText.caption(
                                  text: entry.fileName,
                                  color: ContentColor.first,
                                  maxLines: 1,
                                  textOverflow: TextOverflow.ellipsis,
                                ),
                                const UiSpace.vertical(space: Space.s2),
                                UiText.tiny(
                                  text:
                                      '${_formatDateTime(entry.createdAtEpoch)} • ${CurrencyFormatter.toPersianDigits(BackupService.formatSize(entry.sizeBytes))}',
                                  color: ContentColor.second,
                                  maxLines: 1,
                                  textOverflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: busy ? null : () => _shareBackup(entry),
                            tooltip: AppStrings.backupShareAction,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.share_outlined,
                              size: 18,
                              color: IconColor.primary,
                            ),
                          ),
                          IconButton(
                            onPressed: busy ? null : () => _restoreEntry(entry),
                            tooltip: AppStrings.backupRestoreAction,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.restore_rounded,
                              size: 18,
                              color: IconColor.success,
                            ),
                          ),
                          IconButton(
                            onPressed: busy ? null : () => _deleteEntry(entry),
                            tooltip: AppStrings.delete,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: IconColor.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ],
      );
    });
  }
}

class _MetaRowWidget extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRowWidget({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UiText.caption(text: '$label:', color: ContentColor.second),
        const UiSpace.horizontal(space: Space.s6),
        Expanded(
          child: UiText.caption(
            text: value,
            color: ContentColor.first,
            textAlign: TextAlign.end,
            maxLines: 2,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _WarningActionBannerWidget extends StatelessWidget {
  final String title;
  final String desc;
  final String actionLabel;
  final VoidCallback onTap;

  const _WarningActionBannerWidget({
    required this.title,
    required this.desc,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(10),
      decoration: BoxDecoration(
        color: BgColor.warningLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: IconColor.warning),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiText.caption(text: title, color: ContentColor.warning),
                const UiSpace.vertical(space: Space.s2),
                UiText.tiny(text: desc, color: ContentColor.first, maxLines: 3),
              ],
            ),
          ),
          const UiSpace.horizontal(space: Space.s6),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: UiText.caption(
              text: actionLabel,
              color: ContentColor.warning,
            ),
          ),
        ],
      ),
    );
  }
}
