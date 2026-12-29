import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/bill_occurrence_entity.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:paapp/features/recurring_bills/presentation/utils/recurring_bill_ui.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class BillPaymentSubmitResult {
  final int paidAmount;
  final int paidDateEpoch;
  final int? accountId;
  final String? trackingCode;
  final String? localReceiptSourcePath;
  final String? note;

  const BillPaymentSubmitResult({
    required this.paidAmount,
    required this.paidDateEpoch,
    this.accountId,
    this.trackingCode,
    this.localReceiptSourcePath,
    this.note,
  });
}

Future<BillPaymentSubmitResult?> showBillPaymentSheet({
  required BuildContext context,
  required RecurringBillEntity bill,
  required BillOccurrenceEntity occurrence,
  required int suggestedAmount,
  required List<AccountEntity> activeAccounts,
}) {
  final periodLabel = RecurringBillUi.formatPeriodKey(occurrence.periodKey);
  final dueLabel = JalaliDateUtils.formatEpoch(occurrence.dueDate);

  return UiBottomSheet(
    context,
    title: 'پرداخت ${bill.title}',
    description: 'دوره $periodLabel • سررسید $dueLabel',
    showClose: true,
    content: _BillPaymentSheetContent(
      bill: bill,
      occurrence: occurrence,
      suggestedAmount: suggestedAmount,
      activeAccounts: activeAccounts,
    ),
  ).show<BillPaymentSubmitResult>();
}

class _BillPaymentSheetContent extends StatefulWidget {
  final RecurringBillEntity bill;
  final BillOccurrenceEntity occurrence;
  final int suggestedAmount;
  final List<AccountEntity> activeAccounts;

  const _BillPaymentSheetContent({
    required this.bill,
    required this.occurrence,
    required this.suggestedAmount,
    required this.activeAccounts,
  });

  @override
  State<_BillPaymentSheetContent> createState() =>
      _BillPaymentSheetContentState();
}

class _BillPaymentSheetContentState extends State<_BillPaymentSheetContent> {
  late final TextEditingController _amountController;
  final TextEditingController _trackingController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  Jalali _selectedDate = JalaliDateUtils.todayJalali();
  int? _selectedAccountId;
  String? _pickedReceiptPath;

  @override
  void initState() {
    super.initState();
    final initialAmount = widget.suggestedAmount;
    _amountController = TextEditingController(
      text: initialAmount > 0
          ? NumberFormat.decimalPattern().format(initialAmount)
          : '',
    );
    final defAccId = widget.bill.defaultAccountId;
    if (widget.bill.paymentMethod.showsDefaultAccount &&
        defAccId != null &&
        widget.activeAccounts.any((a) => a.id == defAccId)) {
      _selectedAccountId = defAccId;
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
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.bill.isVariableAmount) ...[
            UiMessageBox.ghost(
              type: MessageBoxType.info,
              title: 'مبلغ متغیر',
              content:
                  'مبلغ دقیق فیش این دوره را وارد کنید. در صورت خواندن مبلغ به ریال از دکمه تبدیل ÷۱۰ استفاده کنید.',
            ),
            const UiSpace.vertical(space: Space.s12),
          ],
          AmountTextFieldWidget(
            controller: _amountController,
            label: AppStrings.paymentAmountLabel,
            requiredField: true,
            showRialToTomanButton: true,
            validator: Validators.positiveAmount,
          ),
          const UiSpace.vertical(space: Space.s12),
          JalaliDatePickerFieldWidget(
            title: AppStrings.paymentDateLabel,
            selectedDate: _selectedDate,
            onChanged: (jalali) {
              setState(() => _selectedDate = jalali);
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
          UiTextField(controller: _trackingController),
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
                    textOverflow: TextOverflow.ellipsis,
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
                    textOverflow: TextOverflow.ellipsis,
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
                  onPressed: () => setState(() => _pickedReceiptPath = null),
                  icon: Icon(Icons.close_rounded, color: IconColor.danger),
                ),
              ],
            ),
          ],
          const UiSpace.vertical(space: Space.s16),
          UiFilledButton(
            expanded: true,
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) {
                return;
              }
              final parsed = CurrencyFormatter.parse(_amountController.text);
              if (parsed == null || parsed <= 0) return;
              Navigator.of(context, rootNavigator: true).pop(
                BillPaymentSubmitResult(
                  paidAmount: parsed,
                  paidDateEpoch: JalaliDateUtils.epochFromJalali(_selectedDate),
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
    );
  }
}
