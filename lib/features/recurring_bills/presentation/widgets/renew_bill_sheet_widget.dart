import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class RenewBillSubmitResult {
  final int newDefaultAmount;
  final int newStartDateEpoch;
  final int? newEndDateEpoch;
  final int? renewalReminderDays;
  final String? note;

  const RenewBillSubmitResult({
    required this.newDefaultAmount,
    required this.newStartDateEpoch,
    this.newEndDateEpoch,
    this.renewalReminderDays,
    this.note,
  });
}

Future<RenewBillSubmitResult?> showRenewBillSheet({
  required BuildContext context,
  required RecurringBillEntity bill,
}) {
  return UiBottomSheet(
    context,
    title: 'تمدید ${bill.title}',
    description:
        'سابقه قرارداد قبلی حفظ می‌شود و قرارداد جدید با مبلغ و تاریخ جدید شروع می‌شود.',
    showClose: true,
    content: _RenewBillSheetContent(bill: bill),
  ).show<RenewBillSubmitResult>();
}

class _RenewBillSheetContent extends StatefulWidget {
  final RecurringBillEntity bill;

  const _RenewBillSheetContent({required this.bill});

  @override
  State<_RenewBillSheetContent> createState() => _RenewBillSheetContentState();
}

class _RenewBillSheetContentState extends State<_RenewBillSheetContent> {
  late final TextEditingController _amountController;
  final TextEditingController _noteController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late Jalali _newStartDate;
  late Jalali _newEndDate;
  bool _hasEndDate = true;
  int? _renewalReminderDays;

  @override
  void initState() {
    super.initState();
    final baseAmount = widget.bill.defaultAmount;
    _amountController = TextEditingController(
      text: baseAmount > 0
          ? NumberFormat.decimalPattern().format(baseAmount)
          : '',
    );
    final oldEnd = widget.bill.endJalali;
    _newStartDate = oldEnd != null
        ? JalaliDateUtils.addDays(oldEnd, 1)
        : JalaliDateUtils.todayJalali();
    _newEndDate = JalaliDateUtils.addMonthsWithClamping(_newStartDate, 12);
    _renewalReminderDays = widget.bill.renewalReminderDays ?? 15;
    _noteController.text = widget.bill.note ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _applyPercentIncrease(int percent) {
    final base = widget.bill.defaultAmount;
    if (base <= 0) return;
    final increased = ((base * (100 + percent)) / 100).round();
    final formatted = NumberFormat.decimalPattern().format(increased);
    setState(() {
      _amountController.text = formatted;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.bill.defaultAmount > 0) ...[
            const FieldLabelWidget(text: 'افزایش سریع مبلغ نسبت به قرارداد قبل'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [10, 20, 25, 30, 40].map((pct) {
                return ActionChip(
                  label: UiText.caption(
                    text: '+${JalaliDateUtils.toPersianDigits('$pct')}٪',
                    color: ContentColor.primary,
                  ),
                  backgroundColor: BgColor.primaryLight,
                  side: BorderSide(color: BorderColor.primary.withValues(alpha: 0.4)),
                  onPressed: () => _applyPercentIncrease(pct),
                );
              }).toList(),
            ),
            const UiSpace.vertical(space: Space.s10),
          ],
          AmountTextFieldWidget(
            controller: _amountController,
            label: 'مبلغ جدید دوره',
            requiredField: true,
            showRialToTomanButton: true,
            validator: Validators.positiveAmount,
          ),
          const UiSpace.vertical(space: Space.s12),
          JalaliDatePickerFieldWidget(
            title: 'تاریخ شروع قرارداد جدید',
            selectedDate: _newStartDate,
            onChanged: (j) => setState(() => _newStartDate = j),
          ),
          const UiSpace.vertical(space: Space.s8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _hasEndDate,
            title: UiText.t5(
              text: AppStrings.billHasEndDateLabel,
              color: ContentColor.first,
            ),
            onChanged: (v) => setState(() => _hasEndDate = v),
          ),
          if (_hasEndDate) ...[
            JalaliDatePickerFieldWidget(
              title: AppStrings.billEndDateLabel,
              selectedDate: _newEndDate,
              onChanged: (j) => setState(() => _newEndDate = j),
            ),
            const UiSpace.vertical(space: Space.s10),
            const FieldLabelWidget(text: AppStrings.billRenewalReminderLabel),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [null, 7, 15, 30].map((days) {
                final selected = _renewalReminderDays == days;
                final label = days == null
                    ? 'بدون یادآور'
                    : '${JalaliDateUtils.toPersianDigits('$days')} روز قبل';
                return ChoiceChip(
                  label: UiText.caption(
                    text: label,
                    color: selected
                        ? ContentColor.onPrimary
                        : ContentColor.first,
                  ),
                  selected: selected,
                  selectedColor: BgColor.primary,
                  backgroundColor: BgColor.third,
                  onSelected: (_) =>
                      setState(() => _renewalReminderDays = days),
                );
              }).toList(),
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.noteLabel,
            optionalText: AppStrings.optional,
          ),
          UiTextField(controller: _noteController, maxLines: 2),
          const UiSpace.vertical(space: Space.s16),
          UiFilledButton(
            expanded: true,
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              final parsed = CurrencyFormatter.parse(_amountController.text);
              if (parsed == null || parsed <= 0) return;
              Navigator.of(context, rootNavigator: true).pop(
                RenewBillSubmitResult(
                  newDefaultAmount: parsed,
                  newStartDateEpoch:
                      JalaliDateUtils.epochFromJalali(_newStartDate),
                  newEndDateEpoch: _hasEndDate
                      ? JalaliDateUtils.epochFromJalali(_newEndDate)
                      : null,
                  renewalReminderDays:
                      _hasEndDate ? _renewalReminderDays : null,
                  note: _noteController.text.trim(),
                ),
              );
            },
            child: UiText.t4(
              text: AppStrings.billRenewAction,
              color: ContentColor.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
