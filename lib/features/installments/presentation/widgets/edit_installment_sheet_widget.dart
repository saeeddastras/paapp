import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/features/installments/domain/entities/installment_entity.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_checkbox.dart';
import 'package:ui_kit/widgets/ui_checkbox_button.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class EditInstallmentPayload {
  final int newAmount;
  final bool applyToFollowingUnpaid;
  final String? chequeSayadiId;
  final String? note;

  const EditInstallmentPayload({
    required this.newAmount,
    required this.applyToFollowingUnpaid,
    this.chequeSayadiId,
    this.note,
  });
}

Future<EditInstallmentPayload?> showEditInstallmentSheet({
  required BuildContext context,
  required InstallmentEntity installment,
  bool showSayadiField = true,
}) async {
  return UiBottomSheet(
    context,
    title:
        '${AppStrings.editInstallmentAmountTitle} #${JalaliDateUtils.toPersianDigits(installment.installmentNumber.toString())}',
    showClose: true,
    content: _EditInstallmentSheetContent(
      installment: installment,
      showSayadiField: showSayadiField,
    ),
  ).show<EditInstallmentPayload>();
}

class _EditInstallmentSheetContent extends StatefulWidget {
  final InstallmentEntity installment;
  final bool showSayadiField;

  const _EditInstallmentSheetContent({
    required this.installment,
    required this.showSayadiField,
  });

  @override
  State<_EditInstallmentSheetContent> createState() =>
      _EditInstallmentSheetContentState();
}

class _EditInstallmentSheetContentState
    extends State<_EditInstallmentSheetContent> {
  late final TextEditingController _amountController;
  late final TextEditingController _sayadiController;
  late final TextEditingController _noteController;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _applyToFollowing = false;
  String? _sayadiError;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: NumberFormat.decimalPattern().format(widget.installment.amount),
    );
    _sayadiController = TextEditingController(
      text: widget.installment.chequeSayadiId ?? '',
    );
    _noteController = TextEditingController(
      text: widget.installment.note ?? '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _sayadiController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmountTextFieldWidget(
            controller: _amountController,
            label: AppStrings.installmentAmountLabel,
            requiredField: true,
            validator: Validators.positiveAmount,
          ),
          const UiSpace.vertical(space: Space.s8),
          UiCheckbox.single(
            child: UiCheckboxButton(
              value: _applyToFollowing,
              onChanged: (val) =>
                  setState(() => _applyToFollowing = val ?? false),
              child: Expanded(
                child: UiText.subtitle(
                  text: AppStrings.applyToFollowingUnpaid,
                  color: ContentColor.second,
                ),
              ),
            ),
          ),
          if (widget.showSayadiField) ...[
            const UiSpace.vertical(space: Space.s12),
            const FieldLabelWidget(
              text: AppStrings.sayadiIdLabel,
              optionalText: AppStrings.optional,
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _sayadiController,
              builder: (context, val, _) {
                final norm =
                    InstallmentPlanSanitizer.normalizeSayadiId(val.text);
                final len = norm?.length ?? 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    UiTextField(
                      controller: _sayadiController,
                      hint: 'شناسه ۱۶ رقمی صیادی',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9۰-۹٠-٩]'),
                        ),
                        LengthLimitingTextInputFormatter(16),
                      ],
                      onChanged: (_) {
                        if (_sayadiError != null) {
                          setState(() => _sayadiError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (_sayadiError != null)
                          Expanded(
                            child: UiText.tiny(
                              text: _sayadiError!,
                              color: ContentColor.danger,
                            ),
                          )
                        else
                          const Spacer(),
                        UiText.tiny(
                          text: len == 16
                              ? '✓ ۱۶ رقم کامل'
                              : '${JalaliDateUtils.toPersianDigits('$len')}/۱۶ رقم',
                          color: len == 16
                              ? ContentColor.success
                              : len > 0
                                  ? ContentColor.warning
                                  : ContentColor.third,
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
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
              final parsed = CurrencyFormatter.parse(_amountController.text);
              if (parsed == null || parsed <= 0) return;

              String? normalizedSayadi = widget.installment.chequeSayadiId;
              if (widget.showSayadiField) {
                normalizedSayadi = InstallmentPlanSanitizer.normalizeSayadiId(
                  _sayadiController.text,
                );
                if (normalizedSayadi != null &&
                    !InstallmentPlanSanitizer.isValidSayadiId(
                      normalizedSayadi,
                    )) {
                  setState(() {
                    _sayadiError = 'شناسه صیادی باید دقیقاً ۱۶ رقم باشد';
                  });
                  return;
                }
              }

              Navigator.of(context, rootNavigator: true).pop(
                EditInstallmentPayload(
                  newAmount: parsed,
                  applyToFollowingUnpaid: _applyToFollowing,
                  chequeSayadiId: normalizedSayadi,
                  note: _noteController.text.trim(),
                ),
              );
            },
            child: UiText.t4(
              text: AppStrings.save,
              color: ContentColor.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
