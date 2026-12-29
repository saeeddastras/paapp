import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class PassChequePayload {
  final int accountId;
  final int passDateEpoch;
  final String? note;

  const PassChequePayload({
    required this.accountId,
    required this.passDateEpoch,
    this.note,
  });
}

Future<PassChequePayload?> showPassChequeSheet({
  required BuildContext context,
  required ChequeEntity cheque,
  required List<AccountEntity> activeAccounts,
}) async {
  return UiBottomSheet(
    context,
    title: AppStrings.passChequeTitle,
    description:
        '${cheque.type.label} • ${cheque.bankName} • ${CurrencyFormatter.format(cheque.amount)}',
    showClose: true,
    content: _PassChequeSheetContent(
      cheque: cheque,
      activeAccounts: activeAccounts,
    ),
  ).show<PassChequePayload>();
}

class _PassChequeSheetContent extends StatefulWidget {
  final ChequeEntity cheque;
  final List<AccountEntity> activeAccounts;

  const _PassChequeSheetContent({
    required this.cheque,
    required this.activeAccounts,
  });

  @override
  State<_PassChequeSheetContent> createState() =>
      _PassChequeSheetContentState();
}

class _PassChequeSheetContentState extends State<_PassChequeSheetContent> {
  final TextEditingController _noteController = TextEditingController();
  int? _accountId;
  Jalali _passJalali = JalaliDateUtils.todayJalali();

  @override
  void initState() {
    super.initState();
    final initial = widget.cheque.accountId;
    if (initial != null &&
        widget.activeAccounts.any((a) => a.id == initial)) {
      _accountId = initial;
    } else if (widget.activeAccounts.isNotEmpty) {
      _accountId = widget.activeAccounts.first.id;
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  AccountEntity? get _selectedAccount {
    for (final a in widget.activeAccounts) {
      if (a.id == _accountId) return a;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final acc = _selectedAccount;
    final insufficientBalance = widget.cheque.type.isIssued &&
        acc != null &&
        acc.currentBalance < widget.cheque.amount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.activeAccounts.isEmpty)
          Container(
            padding: const EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: BgColor.dangerLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: UiText.caption(
              text:
                  'برای پاس کردن چک ابتدا حداقل یک حساب بانکی فعال در بخش حساب‌ها تعریف کنید.',
              color: ContentColor.danger,
            ),
          )
        else ...[
          const FieldLabelWidget(
            text: AppStrings.chequeAccountLabel,
            requiredField: true,
          ),
          UiDropdown<int>(
            initialValue: _accountId,
            items: widget.activeAccounts
                .where((a) => a.id != null)
                .map(
                  (a) => DropdownMenuEntry<int>(
                    value: a.id!,
                    label:
                        '${a.name} (${CurrencyFormatter.format(a.currentBalance)})',
                  ),
                )
                .toList(),
            onSelected: (val) => setState(() => _accountId = val),
          ),
          if (insufficientBalance) ...[
            const UiSpace.vertical(space: Space.s8),
            Container(
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: BgColor.warningLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: IconColor.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: UiText.caption(
                      text:
                          'موجودی فعلی حساب (${CurrencyFormatter.format(acc.currentBalance)}) از مبلغ چک کمتر است؛ در صورت تایید، حساب با موجودی منفی ثبت می‌شود.',
                      color: ContentColor.warning,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
        const UiSpace.vertical(space: Space.s12),
        JalaliDatePickerFieldWidget(
          title: 'تاریخ پاس شدن چک',
          selectedDate: _passJalali,
          onChanged: (j) => setState(() => _passJalali = j),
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
        if (widget.cheque.isLinkedToCommitment) ...[
          const UiSpace.vertical(space: Space.s10),
          Container(
            padding: const EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: BgColor.infoLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: UiText.caption(
              text: widget.cheque.installmentId != null
                  ? 'با پاس شدن این چک، قسط متصل به‌صورت خودکار تسویه می‌شود.'
                  : 'با پاس شدن این چک، دوره هزینه ثابت متصل به‌صورت خودکار پرداخت‌شده ثبت می‌شود.',
              color: ContentColor.info,
            ),
          ),
        ],
        const UiSpace.vertical(space: Space.s16),
        UiFilledButton(
          expanded: true,
          onPressed: _accountId == null
              ? null
              : () {
                  final note = _noteController.text.trim();
                  Navigator.of(context, rootNavigator: true).pop(
                    PassChequePayload(
                      accountId: _accountId!,
                      passDateEpoch:
                          JalaliDateUtils.epochFromJalali(_passJalali),
                      note: note.isEmpty ? null : note,
                    ),
                  );
                },
          child: UiText.t4(
            text: AppStrings.chequePassAction,
            color: ContentColor.onPrimary,
          ),
        ),
      ],
    );
  }
}
