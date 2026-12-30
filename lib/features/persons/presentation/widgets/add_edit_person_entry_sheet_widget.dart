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
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_checkbox.dart';
import 'package:ui_kit/widgets/ui_checkbox_button.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class PersonEntryFormPayload {
  final PersonEntryType type;
  final int amount;
  final String title;
  final String? note;
  final int entryDate;
  final int? dueDate;
  final String? trackingCode;
  final String? localReceiptSourcePath;
  final bool removeExistingReceipt;
  final int? accountId;
  final List<PersonEntryItemEntity> items;

  const PersonEntryFormPayload({
    required this.type,
    required this.amount,
    required this.title,
    this.note,
    required this.entryDate,
    this.dueDate,
    this.trackingCode,
    this.localReceiptSourcePath,
    this.removeExistingReceipt = false,
    this.accountId,
    this.items = const [],
  });
}

Future<PersonEntryFormPayload?> showAddEditPersonEntrySheet({
  required BuildContext context,
  required PersonEntryType initialType,
  required List<AccountEntity> activeAccounts,
  ImageStorageService? imageStorageService,
  PersonEntryEntity? existingEntry,
}) {
  final isEditing = existingEntry != null;
  return UiBottomSheet(
    context,
    title: isEditing
        ? AppStrings.personEditEntryTitle
        : AppStrings.personAddEntryTitle,
    showClose: true,
    content: _AddEditPersonEntrySheetContent(
      initialType: existingEntry?.type ?? initialType,
      activeAccounts: activeAccounts,
      imageStorageService: imageStorageService,
      existingEntry: existingEntry,
    ),
  ).show<PersonEntryFormPayload>();
}

class _DraftItemRow {
  final TextEditingController titleController;
  final TextEditingController amountController;

  _DraftItemRow({String title = '', int? amount})
      : titleController = TextEditingController(text: title),
        amountController = TextEditingController(
          text: amount != null && amount > 0
              ? NumberFormat.decimalPattern().format(amount)
              : '',
        );

  void dispose() {
    titleController.dispose();
    amountController.dispose();
  }
}

class _AddEditPersonEntrySheetContent extends StatefulWidget {
  final PersonEntryType initialType;
  final List<AccountEntity> activeAccounts;
  final ImageStorageService? imageStorageService;
  final PersonEntryEntity? existingEntry;

  const _AddEditPersonEntrySheetContent({
    required this.initialType,
    required this.activeAccounts,
    this.imageStorageService,
    this.existingEntry,
  });

  @override
  State<_AddEditPersonEntrySheetContent> createState() =>
      _AddEditPersonEntrySheetContentState();
}

class _AddEditPersonEntrySheetContentState
    extends State<_AddEditPersonEntrySheetContent> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late PersonEntryType _selectedType;
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _trackingController;
  late final TextEditingController _noteController;

  late Jalali _entryDate;
  late bool _hasDueDate;
  late Jalali _dueDate;
  int? _selectedAccountId;
  String? _existingReceiptPath;
  String? _pickedReceiptPath;
  bool _removeExistingReceipt = false;
  final List<_DraftItemRow> _itemRows = [];
  String? _itemsError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    _selectedType = PersonEntryType.creatableTypes.contains(widget.initialType)
        ? widget.initialType
        : PersonEntryType.debtIncrease;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? NumberFormat.decimalPattern().format(existing.amount)
          : '',
    );
    _trackingController = TextEditingController(
      text: existing?.trackingCode ?? '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');

    _entryDate = existing != null
        ? existing.entryJalali
        : JalaliDateUtils.todayJalali();
    _hasDueDate = existing?.dueDate != null;
    _dueDate = existing?.dueJalali ??
        JalaliDateUtils.addDays(JalaliDateUtils.todayJalali(), 7);
    if (existing?.linkedAccountId != null &&
        widget.activeAccounts.any((a) => a.id == existing!.linkedAccountId)) {
      _selectedAccountId = existing!.linkedAccountId;
    }
    _existingReceiptPath = existing?.receiptPath;

    if (existing != null && existing.items.isNotEmpty) {
      for (final item in existing.items) {
        _itemRows.add(
          _DraftItemRow(title: item.itemTitle, amount: item.itemAmount),
        );
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _trackingController.dispose();
    _noteController.dispose();
    for (final row in _itemRows) {
      row.dispose();
    }
    super.dispose();
  }

  int get _itemsSum {
    var sum = 0;
    for (final row in _itemRows) {
      final parsed = CurrencyFormatter.parse(row.amountController.text) ?? 0;
      if (parsed > 0) sum += parsed;
    }
    return sum;
  }

  void _addItemRow() {
    setState(() {
      _itemsError = null;
      _itemRows.add(_DraftItemRow());
    });
  }

  void _removeItemRow(int index) {
    setState(() {
      _itemsError = null;
      final removed = _itemRows.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (!mounted || picked == null) return;
    setState(() {
      _pickedReceiptPath = picked.path;
      _removeExistingReceipt = false;
    });
  }

  void _submit() {
    setState(() => _itemsError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final builtItems = <PersonEntryItemEntity>[];
    if (_itemRows.isNotEmpty) {
      for (final row in _itemRows) {
        final title = row.titleController.text.trim();
        final amt = CurrencyFormatter.parse(row.amountController.text) ?? 0;
        if (title.isEmpty || amt <= 0) {
          setState(() {
            _itemsError =
                'برای هر قلم ریز باید عنوان و مبلغ معتبر (بزرگ‌تر از صفر) وارد شود.';
          });
          return;
        }
        builtItems.add(
          PersonEntryItemEntity(itemTitle: title, itemAmount: amt),
        );
      }
    }

    final effectiveAmount = builtItems.isNotEmpty
        ? builtItems.fold<int>(0, (s, e) => s + e.itemAmount)
        : (CurrencyFormatter.parse(_amountController.text) ?? 0);

    if (effectiveAmount <= 0) {
      setState(() => _itemsError = AppStrings.invalidAmountError);
      return;
    }

    Navigator.of(context, rootNavigator: true).pop(
      PersonEntryFormPayload(
        type: _selectedType,
        amount: effectiveAmount,
        title: _titleController.text.trim(),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        entryDate: JalaliDateUtils.epochFromJalali(_entryDate),
        dueDate: _hasDueDate ? JalaliDateUtils.epochFromJalali(_dueDate) : null,
        trackingCode: _trackingController.text.trim().isEmpty
            ? null
            : _trackingController.text.trim(),
        localReceiptSourcePath: _pickedReceiptPath,
        removeExistingReceipt: _removeExistingReceipt,
        accountId: _selectedAccountId,
        items: builtItems,
      ),
    );
  }

  Color _typeTextColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease ||
      PersonEntryType.paymentMade =>
        ContentColor.success,
      PersonEntryType.debtIncrease ||
      PersonEntryType.paymentReceived =>
        ContentColor.danger,
    };
  }

  Color _typeIconColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease ||
      PersonEntryType.paymentMade =>
        IconColor.success,
      PersonEntryType.debtIncrease ||
      PersonEntryType.paymentReceived =>
        IconColor.danger,
    };
  }

  Color _typeBorderColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease ||
      PersonEntryType.paymentMade =>
        BorderColor.success,
      PersonEntryType.debtIncrease ||
      PersonEntryType.paymentReceived =>
        BorderColor.danger,
    };
  }

  Color _typeBgColor(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.creditIncrease ||
      PersonEntryType.paymentMade =>
        BgColor.successLight,
      PersonEntryType.debtIncrease ||
      PersonEntryType.paymentReceived =>
        BgColor.dangerLight,
    };
  }

  IconData _typeIcon(PersonEntryType type) {
    return switch (type) {
      PersonEntryType.debtIncrease => Icons.arrow_downward_rounded,
      PersonEntryType.creditIncrease => Icons.arrow_upward_rounded,
      PersonEntryType.paymentMade => Icons.task_alt_rounded,
      PersonEntryType.paymentReceived => Icons.move_to_inbox_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final hasItems = _itemRows.isNotEmpty;
    final itemsTotal = _itemsSum;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabelWidget(text: AppStrings.personEntryTypeLabel),
          Row(
            children: [
              for (var i = 0; i < PersonEntryType.creatableTypes.length; i++) ...[
                if (i > 0) const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: Builder(
                    builder: (_) {
                      final t = PersonEntryType.creatableTypes[i];
                      final selected = _selectedType == t;
                      final textAccent = _typeTextColor(t);
                      final iconAccent = _typeIconColor(t);
                      final borderAccent = _typeBorderColor(t);
                      final softBg = _typeBgColor(t);
                      return InkWell(
                        onTap: () => setState(() => _selectedType = t),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: selected ? softBg : BgColor.second,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? borderAccent
                                  : BorderColor.divider,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _typeIcon(t),
                                  size: 17,
                                  color: selected
                                      ? iconAccent
                                      : IconColor.second,
                                ),
                                const UiSpace.horizontal(space: Space.s4),
                                UiText.caption(
                                  text: t.label,
                                  color: selected
                                      ? textAccent
                                      : ContentColor.first,
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
          const UiSpace.vertical(space: Space.s6),
          UiText.caption(
            text: _selectedType.description,
            color: ContentColor.second,
            maxLines: 2,
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.personEntryTitleLabel,
            requiredField: true,
          ),
          UiTextField(
            controller: _titleController,
            hint: AppStrings.personEntryTitleHint,
            validator: Validators.requiredText,
          ),
          const UiSpace.vertical(space: Space.s12),
          if (!hasItems)
            AmountTextFieldWidget(
              controller: _amountController,
              label: 'مبلغ رویداد',
              requiredField: true,
              showRialToTomanButton: true,
              validator: Validators.positiveAmount,
            )
          else
            UiCard.medium(
              color: BgColor.primaryLight,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: UiText.caption(
                            text: 'جمع کل (قفل‌شده روی اقلام ریز)',
                            color: ContentColor.second,
                            maxLines: 2,
                          ),
                        ),
                        const UiSpace.horizontal(space: Space.s6),
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: IconColor.primary,
                        ),
                      ],
                    ),
                    const UiSpace.vertical(space: Space.s4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: UiText.t2(
                        text: CurrencyFormatter.format(itemsTotal),
                        color: ContentColor.primary,
                      ),
                    ),
                    if (itemsTotal > 0) ...[
                      const UiSpace.vertical(space: Space.s2),
                      UiText.caption(
                        text: CurrencyFormatter.toWords(itemsTotal),
                        color: ContentColor.second,
                        maxLines: 2,
                      ),
                    ],
                    const UiSpace.vertical(space: Space.s4),
                    UiText.tiny(
                      text: AppStrings.personEntryItemsLockedHint,
                      color: ContentColor.second,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
          const UiSpace.vertical(space: Space.s12),
          Row(
            children: [
              Expanded(
                child: UiText.t5(
                  text: AppStrings.personEntryItemsTitle,
                  color: ContentColor.first,
                ),
              ),
              UiTextButton(
                size: UiSize.small,
                fitContent: true,
                onPressed: _addItemRow,
                child: UiText.caption(
                  text: '+ ${AppStrings.personEntryAddItemAction}',
                  color: ContentColor.primary,
                ),
              ),
            ],
          ),
          if (_itemRows.isNotEmpty) ...[
            const UiSpace.vertical(space: Space.s6),
            for (var i = 0; i < _itemRows.length; i++) ...[
              UiCard.small(
                color: BgColor.third,
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: UiText.caption(
                              text:
                                  'قلم ${JalaliDateUtils.toPersianDigits('${i + 1}')}',
                              color: ContentColor.second,
                            ),
                          ),
                          InkWell(
                            onTap: () => _removeItemRow(i),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.all(4),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: IconColor.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const UiSpace.vertical(space: Space.s6),
                      UiTextField(
                        controller: _itemRows[i].titleController,
                        hint: AppStrings.personEntryItemTitleHint,
                      ),
                      const UiSpace.vertical(space: Space.s8),
                      AmountTextFieldWidget(
                        controller: _itemRows[i].amountController,
                        label: 'مبلغ قلم',
                        showWordsHelper: false,
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ),
              const UiSpace.vertical(space: Space.s8),
            ],
          ],
          if (_itemsError != null) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.caption(
              text: _itemsError!,
              color: ContentColor.danger,
              maxLines: 3,
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          JalaliDatePickerFieldWidget(
            title: AppStrings.personEntryDateLabel,
            selectedDate: _entryDate,
            onChanged: (d) => setState(() => _entryDate = d),
          ),
          const UiSpace.vertical(space: Space.s10),
          UiCheckbox.single(
            child: UiCheckboxButton(
              value: _hasDueDate,
              onChanged: (v) => setState(() => _hasDueDate = v ?? false),
              child: Expanded(
                child: UiText.t6(
                  text: AppStrings.personEntryHasDueDateLabel,
                  color: ContentColor.first,
                  maxLines: 2,
                ),
              ),
            ),
          ),
          if (_hasDueDate) ...[
            const UiSpace.vertical(space: Space.s8),
            JalaliDatePickerFieldWidget(
              title: AppStrings.personEntryDueDateLabel,
              selectedDate: _dueDate,
              onChanged: (d) => setState(() => _dueDate = d),
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(
            text: AppStrings.personEntryLinkedAccountLabel,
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
            onSelected: (val) => setState(() => _selectedAccountId = val),
          ),
          if (_selectedAccountId != null) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.caption(
              text: _selectedType.isOutflowFromBank
                  ? AppStrings.personEntryAccountDeductHint
                  : AppStrings.personEntryAccountDepositHint,
              color: _selectedType.isOutflowFromBank
                  ? ContentColor.warning
                  : ContentColor.success,
              maxLines: 2,
            ),
          ],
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
          UiTextField(controller: _noteController, maxLines: 2),
          const UiSpace.vertical(space: Space.s12),
          Row(
            children: [
              Expanded(
                child: UiOutlinedButton.icon(
                  size: UiSize.small,
                  fitContent: true,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: UiText.caption(
                    text: (_pickedReceiptPath == null &&
                            (_existingReceiptPath == null ||
                                _removeExistingReceipt))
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
            _ReceiptPreviewBox(
              file: File(_pickedReceiptPath!),
              onRemove: () => setState(() => _pickedReceiptPath = null),
            ),
          ] else if (_existingReceiptPath != null &&
              !_removeExistingReceipt &&
              widget.imageStorageService != null) ...[
            const UiSpace.vertical(space: Space.s8),
            FutureBuilder<File?>(
              future: widget.imageStorageService!
                  .resolveReceiptFile(_existingReceiptPath),
              builder: (context, snapshot) {
                final file = snapshot.data;
                if (file == null) return const SizedBox.shrink();
                return _ReceiptPreviewBox(
                  file: file,
                  onRemove: () => setState(() => _removeExistingReceipt = true),
                );
              },
            ),
          ],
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

class _ReceiptPreviewBox extends StatelessWidget {
  final File file;
  final VoidCallback onRemove;

  const _ReceiptPreviewBox({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            file,
            height: 120,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        PositionedDirectional(
          top: 6,
          end: 6,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsetsDirectional.all(4),
              decoration: BoxDecoration(
                color: BgColor.danger,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: IconColor.onPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
