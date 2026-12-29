import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class AmountTextFieldWidget extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool requiredField;
  final String? errorMessage;
  final String? Function(String?)? validator;
  final ValueChanged<String?>? onChanged;
  final bool showWordsHelper;
  final bool showRialToTomanButton;

  const AmountTextFieldWidget({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.requiredField = false,
    this.errorMessage,
    this.validator,
    this.onChanged,
    this.showWordsHelper = true,
    this.showRialToTomanButton = false,
  });

  void _convertRialToToman() {
    final parsed = CurrencyFormatter.parse(controller.text);
    if (parsed == null || parsed < 10) return;
    final converted = parsed ~/ 10;
    final formatted = NumberFormat.decimalPattern().format(converted);
    controller.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
    onChanged?.call(formatted);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabelWidget(
          text: label,
          requiredField: requiredField,
        ),
        UiTextField(
          controller: controller,
          hint: hint,
          errorMessage: errorMessage,
          suffixText: AppStrings.toman,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩,]')),
            _AmountThousandsFormatter(),
          ],
          validator: validator,
          onChanged: onChanged,
        ),
        if (showWordsHelper || showRialToTomanButton)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final parsed = CurrencyFormatter.parse(value.text);
              final hasValidAmount = parsed != null && parsed > 0;
              final canConvert = parsed != null && parsed >= 10;
              if (!hasValidAmount && !showRialToTomanButton) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsetsDirectional.only(top: 6),
                child: SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: showWordsHelper && hasValidAmount
                        ? WrapAlignment.spaceBetween
                        : WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (showWordsHelper && hasValidAmount)
                        UiText.caption(
                          text: CurrencyFormatter.toWords(parsed),
                          color: ContentColor.second,
                          maxLines: 2,
                        ),
                      if (showRialToTomanButton && canConvert)
                        InkWell(
                          onTap: _convertRialToToman,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: BgColor.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color:
                                    BorderColor.primary.withValues(alpha: 0.4),
                              ),
                            ),
                            child: UiText.tiny(
                              text: AppStrings.rialToTomanButton,
                              color: ContentColor.primary,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class _AmountThousandsFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.decimalPattern();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cleaned = CurrencyFormatter.toEnglishDigits(newValue.text)
        .replaceAll(',', '')
        .trim();
    if (cleaned.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final parsed = int.tryParse(cleaned);
    if (parsed == null) return oldValue;

    final formatted = _formatter.format(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
