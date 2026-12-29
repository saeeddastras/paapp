import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class EarlySettlementPayload {
  final int discountAmount;
  final int paidDateEpoch;
  final int? accountId;
  final String? trackingCode;
  final String? note;

  const EarlySettlementPayload({
    required this.discountAmount,
    required this.paidDateEpoch,
    this.accountId,
    this.trackingCode,
    this.note,
  });
}

Future<EarlySettlementPayload?> showEarlySettlementSheet({
  required BuildContext context,
  required int totalRemaining,
  required List<AccountEntity> activeAccounts,
  int? initialAccountId,
  String? discountLabel,
}) async {
  return UiBottomSheet(
    context,
    title: AppStrings.earlySettlement,
    description:
        'کل مانده اقساط باز: ${CurrencyFormatter.format(totalRemaining)}',
    showClose: true,
    content: _EarlySettlementSheetContent(
      totalRemaining: totalRemaining,
      activeAccounts: activeAccounts,
      initialAccountId: initialAccountId,
      discountLabel: discountLabel,
    ),
  ).show<EarlySettlementPayload>();
}

class _EarlySettlementSheetContent extends StatefulWidget {
  final int totalRemaining;
  final List<AccountEntity> activeAccounts;
  final int? initialAccountId;
  final String? discountLabel;

  const _EarlySettlementSheetContent({
    required this.totalRemaining,
    required this.activeAccounts,
    this.initialAccountId,
    this.discountLabel,
  });

  @override
  State<_EarlySettlementSheetContent> createState() =>
      _EarlySettlementSheetContentState();
}

class _EarlySettlementSheetContentState
    extends State<_EarlySettlementSheetContent> {
  final TextEditingController _discountController =
      TextEditingController(text: '0');
  final TextEditingController _trackingController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  DateTime _selectedDate = DateTime.now();
  int? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    if (widget.initialAccountId != null &&
        widget.activeAccounts.any((a) => a.id == widget.initialAccountId)) {
      _selectedAccountId = widget.initialAccountId;
    }
  }

  @override
  void dispose() {
    _discountController.dispose();
    _trackingController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final discount = CurrencyFormatter.parse(_discountController.text) ?? 0;
    final payable =
        (widget.totalRemaining - discount).clamp(0, widget.totalRemaining);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmountTextFieldWidget(
            controller: _discountController,
            label:
                widget.discountLabel ?? AppStrings.earlySettlementDiscountLabel,
            onChanged: (_) => setState(() {}),
            validator: (val) {
              final parsed = CurrencyFormatter.parse(val ?? '') ?? 0;
              if (parsed < 0 || parsed > widget.totalRemaining) {
                return 'مبلغ تخفیف باید بین ۰ تا مانده کل باشد';
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s12),
          UiCard.small(
            color: BgColor.primaryLight,
            child: Row(
              children: [
                Expanded(
                  child: UiText.t4(
                    text: AppStrings.payableAmountLabel,
                    color: ContentColor.first,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Flexible(
                  child: UiText.t3(
                    text: CurrencyFormatter.format(payable),
                    color: ContentColor.primary,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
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
          const UiSpace.vertical(space: Space.s16),
          UiFilledButton(
            expanded: true,
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              final parsedDiscount =
                  CurrencyFormatter.parse(_discountController.text) ?? 0;
              Navigator.of(context, rootNavigator: true).pop(
                EarlySettlementPayload(
                  discountAmount: parsedDiscount,
                  paidDateEpoch: JalaliDateUtils.epochFromJalali(
                    Jalali.fromDateTime(_selectedDate),
                  ),
                  accountId: _selectedAccountId,
                  trackingCode: _trackingController.text.trim(),
                  note: _noteController.text.trim(),
                ),
              );
            },
            child: UiText.t4(
              text: AppStrings.confirm,
              color: ContentColor.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
