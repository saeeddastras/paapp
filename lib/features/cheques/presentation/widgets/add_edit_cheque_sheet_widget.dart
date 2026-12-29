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
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class AddEditChequePayload {
  final ChequeType type;
  final int amount;
  final int dueDateEpoch;
  final String bankName;
  final String? sayadiId;
  final int? accountId;
  final int? personId;
  final bool isSayadRegistered;
  final String? localReceiptSourcePath;
  final bool clearReceiptPath;
  final String? note;

  const AddEditChequePayload({
    required this.type,
    required this.amount,
    required this.dueDateEpoch,
    required this.bankName,
    this.sayadiId,
    this.accountId,
    this.personId,
    this.isSayadRegistered = true,
    this.localReceiptSourcePath,
    this.clearReceiptPath = false,
    this.note,
  });
}

Future<AddEditChequePayload?> showAddEditChequeSheet({
  required BuildContext context,
  required List<AccountEntity> activeAccounts,
  required List<PersonEntity> persons,
  ChequeEntity? existing,
  ChequeType initialType = ChequeType.issued,
  int? initialAmount,
  int? initialDueDateEpoch,
  String? initialBankName,
  int? initialAccountId,
  int? initialPersonId,
  String? initialNote,
}) async {
  final isEdit = existing != null;
  return UiBottomSheet(
    context,
    title: isEdit ? AppStrings.editChequeTitle : AppStrings.addChequeTitle,
    description: isEdit
        ? 'مشخصات چک را ویرایش کنید.'
        : 'چک صادره یا دریافتی را با شناسه صیادی ثبت کنید.',
    showClose: true,
    content: _AddEditChequeSheetContent(
      activeAccounts: activeAccounts,
      persons: persons,
      existing: existing,
      initialType: initialType,
      initialAmount: initialAmount,
      initialDueDateEpoch: initialDueDateEpoch,
      initialBankName: initialBankName,
      initialAccountId: initialAccountId,
      initialPersonId: initialPersonId,
      initialNote: initialNote,
    ),
  ).show<AddEditChequePayload>();
}

class _AddEditChequeSheetContent extends StatefulWidget {
  final List<AccountEntity> activeAccounts;
  final List<PersonEntity> persons;
  final ChequeEntity? existing;
  final ChequeType initialType;
  final int? initialAmount;
  final int? initialDueDateEpoch;
  final String? initialBankName;
  final int? initialAccountId;
  final int? initialPersonId;
  final String? initialNote;

  const _AddEditChequeSheetContent({
    required this.activeAccounts,
    required this.persons,
    this.existing,
    required this.initialType,
    this.initialAmount,
    this.initialDueDateEpoch,
    this.initialBankName,
    this.initialAccountId,
    this.initialPersonId,
    this.initialNote,
  });

  @override
  State<_AddEditChequeSheetContent> createState() =>
      _AddEditChequeSheetContentState();
}

class _AddEditChequeSheetContentState
    extends State<_AddEditChequeSheetContent> {
  static const List<String> _commonBanks = [
    'ملت',
    'ملی',
    'صادرات',
    'تجارت',
    'سپه',
    'پارسیان',
    'پاسارگاد',
    'سامان',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _amountController;
  late final TextEditingController _bankController;
  late final TextEditingController _sayadiController;
  late final TextEditingController _noteController;

  late ChequeType _type;
  late Jalali _dueJalali;
  int? _accountId;
  int? _personId;
  late bool _isSayadRegistered;
  String? _localImagePath;
  bool _clearExistingImage = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final dec = NumberFormat.decimalPattern();

    _type = existing?.type ?? widget.initialType;
    final amt = existing?.amount ?? widget.initialAmount;
    _amountController = TextEditingController(
      text: amt != null && amt > 0 ? dec.format(amt) : '',
    );
    _bankController = TextEditingController(
      text: existing?.bankName ?? widget.initialBankName ?? '',
    );
    _sayadiController = TextEditingController(
      text: existing?.sayadiId ?? '',
    );
    _noteController = TextEditingController(
      text: existing?.note ?? widget.initialNote ?? '',
    );

    final epoch = existing?.dueDate ?? widget.initialDueDateEpoch;
    _dueJalali = epoch != null
        ? JalaliDateUtils.jalaliFromEpoch(epoch)
        : JalaliDateUtils.todayJalali();

    final rawAccId = existing?.accountId ?? widget.initialAccountId;
    if (rawAccId != null &&
        widget.activeAccounts.any((a) => a.id == rawAccId)) {
      _accountId = rawAccId;
    }

    final rawPersonId = existing?.personId ?? widget.initialPersonId;
    if (rawPersonId != null &&
        widget.persons.any((p) => p.id == rawPersonId)) {
      _personId = rawPersonId;
    }

    _isSayadRegistered = existing?.isSayadRegistered ?? true;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _bankController.dispose();
    _sayadiController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(source: source);
    if (file == null || !mounted) return;
    setState(() {
      _localImagePath = file.path;
      _clearExistingImage = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingReceipt =
        (widget.existing?.receiptPath?.trim().isNotEmpty ?? false) &&
            !_clearExistingImage;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabelWidget(text: AppStrings.chequeTypeLabel),
          Row(
            children: ChequeType.values.map((t) {
              final selected = _type == t;
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: t == ChequeType.issued ? 6 : 0,
                  ),
                  child: InkWell(
                    onTap: () => setState(() => _type = t),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? (t.isIssued
                                ? BgColor.dangerLight
                                : BgColor.successLight)
                            : BgColor.third,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? (t.isIssued
                                  ? BorderColor.danger
                                  : BorderColor.success)
                              : BorderColor.first,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            t.isIssued
                                ? Icons.north_east_rounded
                                : Icons.south_west_rounded,
                            size: 16,
                            color: selected
                                ? (t.isIssued
                                    ? IconColor.danger
                                    : IconColor.success)
                                : IconColor.second,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: UiText.caption(
                              text: t.label,
                              color: ContentColor.first,
                              maxLines: 1,
                              textOverflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const UiSpace.vertical(space: Space.s12),
          AmountTextFieldWidget(
            controller: _amountController,
            label: 'مبلغ چک',
            requiredField: true,
            showRialToTomanButton: true,
            validator: Validators.positiveAmount,
          ),
          const UiSpace.vertical(space: Space.s12),
          JalaliDatePickerFieldWidget(
            title: AppStrings.chequeDueDateLabel,
            selectedDate: _dueJalali,
            onChanged: (j) => setState(() => _dueJalali = j),
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.chequeBankNameLabel,
            requiredField: true,
          ),
          UiTextField(
            controller: _bankController,
            hint: 'مثلاً: بانک ملت یا ملی',
            validator: Validators.requiredText,
          ),
          const UiSpace.vertical(space: Space.s6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _commonBanks
                .map(
                  (name) => ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: BgColor.third,
                    side: BorderSide(color: BorderColor.first),
                    label: UiText.tiny(
                      text: 'بانک $name',
                      color: ContentColor.first,
                    ),
                    onPressed: () =>
                        setState(() => _bankController.text = 'بانک $name'),
                  ),
                )
                .toList(),
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.sayadiIdLabel,
            optionalText: AppStrings.optional,
          ),
          UiTextField(
            controller: _sayadiController,
            keyboardType: TextInputType.number,
            maxLength: 16,
            hint: '۱۶ رقم شناسه صیادی',
            validator: (v) {
              final norm = InstallmentPlanSanitizer.normalizeSayadiId(v);
              if (norm != null &&
                  !InstallmentPlanSanitizer.isValidSayadiId(norm)) {
                return 'شناسه صیادی باید دقیقاً ۱۶ رقم باشد';
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s6),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 10,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: _isSayadRegistered ? BgColor.third : BgColor.warningLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: UiText.caption(
                    text: AppStrings.chequeSayadRegisteredLabel,
                    color: _isSayadRegistered
                        ? ContentColor.first
                        : ContentColor.warning,
                  ),
                ),
                Switch(
                  value: _isSayadRegistered,
                  onChanged: (v) => setState(() => _isSayadRegistered = v),
                ),
              ],
            ),
          ),
          if (widget.activeAccounts.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s12),
            const FieldLabelWidget(
              text: AppStrings.chequeAccountLabel,
              optionalText: AppStrings.optional,
            ),
            UiDropdown<int?>(
              initialValue: _accountId,
              items: [
                const DropdownMenuEntry<int?>(
                  value: null,
                  label: AppStrings.noLinkedAccount,
                ),
                ...widget.activeAccounts
                    .where((a) => a.id != null)
                    .map(
                      (a) => DropdownMenuEntry<int?>(
                        value: a.id,
                        label:
                            '${a.name} (${CurrencyFormatter.format(a.currentBalance)})',
                      ),
                    ),
              ],
              onSelected: (val) => setState(() => _accountId = val),
            ),
            if (_type.isIssued) ...[
              const UiSpace.vertical(space: Space.s4),
              UiText.tiny(
                text: AppStrings.chequeAccountCoverageHint,
                color: ContentColor.second,
              ),
            ],
          ],
          if (widget.persons.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s12),
            const FieldLabelWidget(
              text: AppStrings.chequePersonLabel,
              optionalText: AppStrings.optional,
            ),
            UiDropdown<int?>(
              initialValue: _personId,
              items: [
                const DropdownMenuEntry<int?>(
                  value: null,
                  label: AppStrings.noLinkedPerson,
                ),
                ...widget.persons
                    .where((p) => p.id != null)
                    .map(
                      (p) => DropdownMenuEntry<int?>(
                        value: p.id,
                        label: p.name,
                      ),
                    ),
              ],
              onSelected: (val) => setState(() => _personId = val),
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
          const UiSpace.vertical(space: Space.s12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              UiOutlinedButton.icon(
                size: UiSize.small,
                fitContent: true,
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 17),
                label: UiText.caption(
                  text: _localImagePath != null || hasExistingReceipt
                      ? 'تغییر تصویر چک'
                      : 'تصویر چک (گالری)',
                  color: ContentColor.primary,
                ),
              ),
              UiOutlinedButton.icon(
                size: UiSize.small,
                fitContent: true,
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined, size: 17),
                label: UiText.caption(
                  text: AppStrings.receiptFromCamera,
                  color: ContentColor.primary,
                ),
              ),
              if (_localImagePath != null || hasExistingReceipt)
                UiTextButton(
                  size: UiSize.small,
                  fitContent: true,
                  foregroundColor: ContentColor.danger,
                  onPressed: () => setState(() {
                    _localImagePath = null;
                    _clearExistingImage = true;
                  }),
                  child: UiText.caption(
                    text: 'حذف تصویر',
                    color: ContentColor.danger,
                  ),
                ),
            ],
          ),
          if (_localImagePath != null) ...[
            const UiSpace.vertical(space: Space.s8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(
                File(_localImagePath!),
                height: 110,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          const UiSpace.vertical(space: Space.s16),
          UiFilledButton(
            expanded: true,
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              final amount = CurrencyFormatter.parse(_amountController.text);
              if (amount == null || amount <= 0) return;

              final sayadi = InstallmentPlanSanitizer.normalizeSayadiId(
                _sayadiController.text,
              );
              final note = _noteController.text.trim();
              Navigator.of(context, rootNavigator: true).pop(
                AddEditChequePayload(
                  type: _type,
                  amount: amount,
                  dueDateEpoch: JalaliDateUtils.epochFromJalali(_dueJalali),
                  bankName: _bankController.text.trim(),
                  sayadiId: sayadi,
                  accountId: _accountId,
                  personId: _personId,
                  isSayadRegistered: _isSayadRegistered,
                  localReceiptSourcePath: _localImagePath,
                  clearReceiptPath: _clearExistingImage,
                  note: note.isEmpty ? null : note,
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
