import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/entities/installment_payment_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_divider.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

sealed class InstallmentSheetAction {}

final class SubmitInstallmentPaymentAction extends InstallmentSheetAction {
  final int amount;
  final int paidDateEpoch;
  final int? accountId;
  final String? trackingCode;
  final String? localReceiptSourcePath;
  final String? note;

  SubmitInstallmentPaymentAction({
    required this.amount,
    required this.paidDateEpoch,
    this.accountId,
    this.trackingCode,
    this.localReceiptSourcePath,
    this.note,
  });
}

final class RollbackInstallmentPaymentAction extends InstallmentSheetAction {
  final int paymentId;

  RollbackInstallmentPaymentAction(this.paymentId);
}

Future<InstallmentSheetAction?> showInstallmentPaymentSheet({
  required BuildContext context,
  required InstallmentEntity installment,
  required List<InstallmentPaymentEntity> existingPayments,
  required List<AccountEntity> activeAccounts,
  required ImageStorageService imageStorageService,
  int? initialAccountId,
}) async {
  final remaining = installment.remainingAmount;
  return UiBottomSheet(
    context,
    title:
        'قسط شماره ${JalaliDateUtils.toPersianDigits(installment.installmentNumber.toString())}',
    description:
        'سررسید: ${JalaliDateUtils.formatEpoch(installment.dueDate)} • مانده: ${CurrencyFormatter.format(remaining)}',
    showClose: true,
    content: _InstallmentPaymentSheetContent(
      installment: installment,
      existingPayments: existingPayments,
      activeAccounts: activeAccounts,
      imageStorageService: imageStorageService,
      initialAccountId: initialAccountId,
    ),
  ).show<InstallmentSheetAction>();
}

class _InstallmentPaymentSheetContent extends StatefulWidget {
  final InstallmentEntity installment;
  final List<InstallmentPaymentEntity> existingPayments;
  final List<AccountEntity> activeAccounts;
  final ImageStorageService imageStorageService;
  final int? initialAccountId;

  const _InstallmentPaymentSheetContent({
    required this.installment,
    required this.existingPayments,
    required this.activeAccounts,
    required this.imageStorageService,
    this.initialAccountId,
  });

  @override
  State<_InstallmentPaymentSheetContent> createState() =>
      _InstallmentPaymentSheetContentState();
}

class _InstallmentPaymentSheetContentState
    extends State<_InstallmentPaymentSheetContent> {
  late final TextEditingController _amountController;
  final TextEditingController _trackingController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  DateTime _selectedDate = DateTime.now();
  int? _selectedAccountId;
  String? _pickedReceiptPath;

  @override
  void initState() {
    super.initState();
    final remaining = widget.installment.remainingAmount;
    _amountController = TextEditingController(
      text: remaining > 0 ? NumberFormat.decimalPattern().format(remaining) : '',
    );
    if (widget.initialAccountId != null &&
        widget.activeAccounts.any((a) => a.id == widget.initialAccountId)) {
      _selectedAccountId = widget.initialAccountId;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _trackingController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (!mounted || picked == null) return;
    setState(() => _pickedReceiptPath = picked.path);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.installment.remainingAmount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (remaining > 0)
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AmountTextFieldWidget(
                  controller: _amountController,
                  label: AppStrings.paymentAmountLabel,
                  requiredField: true,
                  validator: (v) {
                    final base = Validators.positiveAmount(v);
                    if (base != null) return base;
                    final parsed = CurrencyFormatter.parse(v ?? '');
                    if (parsed != null && parsed > remaining) {
                      return 'مبلغ نمی‌تواند بیشتر از مانده (${CurrencyFormatter.format(remaining)}) باشد';
                    }
                    return null;
                  },
                ),
                const UiSpace.vertical(space: Space.s12),
                JalaliDatePickerFieldWidget(
                  title: AppStrings.paymentDateLabel,
                  selectedDate: Jalali.fromDateTime(_selectedDate),
                  onChanged: (jalali) {
                    setState(() => _selectedDate = jalali.toDateTime());
                  },
                ),
                const UiSpace.vertical(space: Space.s12),
                const FieldLabelWidget(
                  text: AppStrings.paymentAccountLabel,
                  optionalText: AppStrings.optional,
                ),
                UiDropdown<int?>(
                  initialValue: _selectedAccountId,
                  items: [
                    const DropdownMenuEntry<int?>(
                      value: null,
                      label: AppStrings.noLinkedAccount,
                    ),
                    ...widget.activeAccounts.map(
                      (acc) => DropdownMenuEntry<int?>(
                        value: acc.id,
                        label:
                            '${acc.name} (${CurrencyFormatter.format(acc.currentBalance)})',
                      ),
                    ),
                  ],
                  onSelected: (val) => _selectedAccountId = val,
                ),
                const UiSpace.vertical(space: Space.s12),
                const FieldLabelWidget(
                  text: AppStrings.trackingCodeLabel,
                  optionalText: AppStrings.optional,
                ),
                UiTextField(
                  controller: _trackingController,
                ),
                const UiSpace.vertical(space: Space.s12),
                const FieldLabelWidget(
                  text: AppStrings.noteLabel,
                  optionalText: AppStrings.optional,
                ),
                UiTextField(
                  controller: _noteController,
                  maxLines: 2,
                ),
                const UiSpace.vertical(space: Space.s12),
                Row(
                  children: [
                    Expanded(
                      child: UiOutlinedButton.icon(
                        size: UiSize.small,
                        fitContent: true,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: UiText.caption(
                          text: _pickedReceiptPath == null
                              ? AppStrings.receiptFromGallery
                              : AppStrings.changeReceipt,
                          color: ContentColor.primary,
                          maxLines: 1,
                        ),
                        onPressed: () => _pickImage(ImageSource.gallery),
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Expanded(
                      child: UiOutlinedButton.icon(
                        size: UiSize.small,
                        fitContent: true,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: UiText.caption(
                          text: AppStrings.receiptFromCamera,
                          color: ContentColor.primary,
                          maxLines: 1,
                        ),
                        onPressed: () => _pickImage(ImageSource.camera),
                      ),
                    ),
                  ],
                ),
                if (_pickedReceiptPath != null) ...[
                  const UiSpace.vertical(space: Space.s8),
                  Stack(
                    alignment: AlignmentDirectional.topEnd,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(_pickedReceiptPath!),
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setState(() => _pickedReceiptPath = null),
                        icon: Icon(
                          Icons.close_rounded,
                          color: IconColor.danger,
                        ),
                      ),
                    ],
                  ),
                ],
                const UiSpace.vertical(space: Space.s12),
                UiFilledButton(
                  expanded: true,
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) {
                      return;
                    }
                    final parsed =
                        CurrencyFormatter.parse(_amountController.text);
                    if (parsed == null || parsed <= 0) return;
                    Navigator.of(context, rootNavigator: true).pop(
                      SubmitInstallmentPaymentAction(
                        amount: parsed,
                        paidDateEpoch: JalaliDateUtils.epochFromJalali(
                          Jalali.fromDateTime(_selectedDate),
                        ),
                        accountId: _selectedAccountId,
                        trackingCode: _trackingController.text.trim(),
                        localReceiptSourcePath: _pickedReceiptPath,
                        note: _noteController.text.trim(),
                      ),
                    );
                  },
                  child: UiText.t4(
                    text: AppStrings.submitPayment,
                    color: ContentColor.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        if (widget.existingPayments.isNotEmpty) ...[
          if (remaining > 0) ...[
            const UiSpace.vertical(space: Space.s16),
            const UiDivider.horizontal(),
            const UiSpace.vertical(space: Space.s12),
          ],
          UiText.t4(
            text: AppStrings.paymentHistoryTitle,
            color: ContentColor.first,
          ),
          const UiSpace.vertical(space: Space.s8),
          ...widget.existingPayments.map(
            (payment) => Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 8),
              child: _PaymentHistoryItemWidget(
                payment: payment,
                imageStorageService: widget.imageStorageService,
                onRollback: () {
                  if (payment.id == null) return;
                  Navigator.of(context, rootNavigator: true)
                      .pop(RollbackInstallmentPaymentAction(payment.id!));
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _PaymentHistoryItemWidget extends StatelessWidget {
  final InstallmentPaymentEntity payment;
  final ImageStorageService imageStorageService;
  final VoidCallback onRollback;

  const _PaymentHistoryItemWidget({
    required this.payment,
    required this.imageStorageService,
    required this.onRollback,
  });

  Future<void> _showReceiptDialog(BuildContext context, File file) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(8),
              child: UiTextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: UiText.t4(
                  text: AppStrings.close,
                  color: ContentColor.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return UiCard.small(
      color: BgColor.first,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.t4(
                      text: CurrencyFormatter.format(payment.amount),
                      color: ContentColor.success,
                    ),
                    const UiSpace.vertical(space: Space.s2),
                    UiText.caption(
                      text:
                          'تاریخ: ${JalaliDateUtils.formatEpoch(payment.paidDate)}${payment.isEarlySettlement ? ' • تسویه زودهنگام' : ''}',
                      color: ContentColor.second,
                    ),
                  ],
                ),
              ),
              if (!payment.isEarlySettlement)
                UiTextButton(
                  size: UiSize.small,
                  fitContent: true,
                  foregroundColor: ContentColor.danger,
                  onPressed: onRollback,
                  child: UiText.caption(
                    text: AppStrings.rollbackPayment,
                    color: ContentColor.danger,
                  ),
                ),
            ],
          ),
          if (payment.trackingCode != null &&
              payment.trackingCode!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.caption(
              text: 'کد پیگیری: ${payment.trackingCode}',
              color: ContentColor.second,
            ),
          ],
          if (payment.note != null && payment.note!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.caption(
              text: payment.note!,
              color: ContentColor.second,
            ),
          ],
          if (payment.receiptPath != null &&
              payment.receiptPath!.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s6),
            FutureBuilder<File?>(
              future:
                  imageStorageService.resolveReceiptFile(payment.receiptPath),
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) return const SizedBox.shrink();
                return Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: UiOutlinedButton.icon(
                    size: UiSize.small,
                    fitContent: true,
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: UiText.caption(
                      text: 'مشاهده تصویر رسید',
                      color: ContentColor.primary,
                    ),
                    onPressed: () => _showReceiptDialog(context, file),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
