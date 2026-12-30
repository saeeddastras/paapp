import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_checkbox.dart';
import 'package:ui_kit/widgets/ui_checkbox_button.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class PersonFormPayload {
  final String name;
  final String? phone;
  final String? cardNumber;
  final String? iban;
  final PersonGroupTag groupTag;
  final bool includeInNetWorth;

  const PersonFormPayload({
    required this.name,
    this.phone,
    this.cardNumber,
    this.iban,
    required this.groupTag,
    required this.includeInNetWorth,
  });
}

Future<PersonFormPayload?> showAddEditPersonSheet({
  required BuildContext context,
  PersonEntity? initialPerson,
}) {
  final isEditing = initialPerson != null;
  return UiBottomSheet(
    context,
    title: isEditing ? AppStrings.editPersonTitle : AppStrings.addPersonTitle,
    showClose: true,
    content: _AddEditPersonSheetContent(initialPerson: initialPerson),
  ).show<PersonFormPayload>();
}

class _AddEditPersonSheetContent extends StatefulWidget {
  final PersonEntity? initialPerson;

  const _AddEditPersonSheetContent({this.initialPerson});

  @override
  State<_AddEditPersonSheetContent> createState() =>
      _AddEditPersonSheetContentState();
}

class _AddEditPersonSheetContentState
    extends State<_AddEditPersonSheetContent> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cardController;
  late final TextEditingController _ibanController;
  late PersonGroupTag _groupTag;
  late bool _includeInNetWorth;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPerson;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _phoneController = TextEditingController(text: initial?.phone ?? '');
    _cardController = TextEditingController(text: initial?.cardNumber ?? '');
    _ibanController = TextEditingController(text: initial?.iban ?? '');
    _groupTag = initial?.group ?? PersonGroupTag.other;
    _includeInNetWorth = initial?.includeInNetWorth ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cardController.dispose();
    _ibanController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context, rootNavigator: true).pop(
      PersonFormPayload(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        cardNumber: _cardController.text.trim().isEmpty
            ? null
            : _cardController.text.trim(),
        iban: _ibanController.text.trim().isEmpty
            ? null
            : _ibanController.text.trim(),
        groupTag: _groupTag,
        includeInNetWorth: _includeInNetWorth,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabelWidget(
            text: AppStrings.personNameLabel,
            requiredField: true,
          ),
          UiTextField(
            controller: _nameController,
            hint: AppStrings.personNameHint,
            validator: Validators.requiredText,
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(text: AppStrings.personGroupLabel),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: PersonGroupTag.values.map((tag) {
              final selected = _groupTag == tag;
              return ChoiceChip(
                showCheckmark: false,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                label: UiText.caption(
                  text: tag.label,
                  color: selected
                      ? ContentColor.onPrimary
                      : ContentColor.first,
                ),
                selected: selected,
                selectedColor: BgColor.primary,
                backgroundColor: BgColor.second,
                side: BorderSide(
                  color: selected ? BorderColor.primary : BorderColor.divider,
                ),
                onSelected: (_) => setState(() => _groupTag = tag),
              );
            }).toList(),
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.personPhoneLabel,
            optionalText: AppStrings.optional,
          ),
          UiTextField(
            controller: _phoneController,
            hint: AppStrings.personPhoneHint,
            keyboardType: TextInputType.phone,
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.personCardLabel,
            optionalText: AppStrings.optional,
          ),
          UiTextField(
            controller: _cardController,
            hint: '6037991122334455',
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩\s-]')),
            ],
            validator: (val) {
              final raw = val?.trim() ?? '';
              if (raw.isEmpty) return null;
              final digits = CurrencyFormatter.toEnglishDigits(raw)
                  .replaceAll(RegExp(r'\D'), '');
              if (digits.length != 16) {
                return 'شماره کارت باید ۱۶ رقم باشد';
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.personIbanLabel,
            optionalText: AppStrings.optional,
          ),
          UiTextField(
            controller: _ibanController,
            hint: 'IR000000000000000000000000',
            validator: (val) {
              final raw = val?.trim() ?? '';
              if (raw.isEmpty) return null;
              var cleaned = CurrencyFormatter.toEnglishDigits(raw)
                  .replaceAll(RegExp(r'\s+|-'), '')
                  .toUpperCase();
              if (RegExp(r'^\d{24}$').hasMatch(cleaned)) {
                cleaned = 'IR$cleaned';
              }
              if (!RegExp(r'^IR\d{24}$').hasMatch(cleaned)) {
                return 'شماره شبا باید ۲۴ رقم (با پیشوند IR) باشد';
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s12),
          UiCheckbox.single(
            child: UiCheckboxButton(
              value: _includeInNetWorth,
              onChanged: (val) =>
                  setState(() => _includeInNetWorth = val ?? true),
              child: Expanded(
                child: UiText.t6(
                  text: AppStrings.personIncludeInNetWorthLabel,
                  color: ContentColor.first,
                  maxLines: 2,
                ),
              ),
            ),
          ),
          const UiSpace.vertical(space: Space.s16),
          Row(
            children: [
              Expanded(
                child: UiOutlinedButton(
                  expanded: true,
                  onPressed: () =>
                      Navigator.of(context, rootNavigator: true).pop(),
                  child: UiText.t5(
                    text: AppStrings.cancel,
                    color: ContentColor.primary,
                  ),
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiFilledButton(
                  expanded: true,
                  onPressed: _submit,
                  child: UiText.t5(
                    text: AppStrings.save,
                    color: ContentColor.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
