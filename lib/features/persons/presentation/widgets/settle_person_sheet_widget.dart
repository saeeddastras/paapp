import 'dart:io';
import 'dart:math' as math;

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

class PersonSettlementFormPayload {
  final PersonEntryType type;
  final int amount;
  final String title;
  final String? note;
  final int entryDate;
  final String? trackingCode;
  final String? localReceiptSourcePath;
  final bool removeExistingReceipt;
  final int? accountId;
  final int? targetEntryId;
  final bool closePeriodAfterSettle;

  const PersonSettlementFormPayload({
    required this.type,
    required this.amount,
    required this.title,
    this.note,
    required this.entryDate,
    this.trackingCode,
    this.localReceiptSourcePath,
    this.removeExistingReceipt = false,
    this.accountId,
    this.targetEntryId,
    this.closePeriodAfterSettle = false,
  });
}

Future<PersonSettlementFormPayload?> showSettlePersonSheet({
  required BuildContext context,
  required String personName,
  required int currentNetBalance,
  required List<AccountEntity> activeAccounts,
  ImageStorageService? imageStorageService,
  PersonEntryEntity? existingEntry,
  PersonEntryEntity? targetEntry,
}) {
  final isDebtSettlement = existingEntry != null
      ? existingEntry.type == PersonEntryType.paymentMade
      : targetEntry != null
          ? targetEntry.type == PersonEntryType.debtIncrease
          : currentNetBalance < 0;

  final int maxSettleableAmount;
  if (existingEntry != null) {
    if (targetEntry != null) {
      maxSettleableAmount = targetEntry.remainingAmount + existingEntry.amount;
    } else {
      maxSettleableAmount = (isDebtSettlement
              ? math.max(0, -currentNetBalance)
              : math.max(0, currentNetBalance)) +
          existingEntry.amount;
    }
  } else if (targetEntry != null) {
    maxSettleableAmount = targetEntry.remainingAmount;
  } else {
    maxSettleableAmount = currentNetBalance.abs();
  }

  final title = targetEntry != null
      ? '${AppStrings.personSettleItemAction} • ${targetEntry.title}'
      : isDebtSettlement
          ? '${AppStrings.personSettleDebtAction} با $personName'
          : '${AppStrings.personSettleReceivableAction} از $personName';

  return UiBottomSheet(
    context,
    title: title,
    showClose: true,
    content: _SettlePersonSheetContent(
      personName: personName,
      currentNetBalance: currentNetBalance,
      isDebtSettlement: isDebtSettlement,
      maxSettleableAmount: maxSettleableAmount,
      activeAccounts: activeAccounts,
      imageStorageService: imageStorageService,
      existingEntry: existingEntry,
      targetEntry: targetEntry,
    ),
  ).show<PersonSettlementFormPayload>();
}

class _SettlePersonSheetContent extends StatefulWidget {
  final String personName;
  final int currentNetBalance;
  final bool isDebtSettlement;
  final int maxSettleableAmount;
  final List<AccountEntity> activeAccounts;
  final ImageStorageService? imageStorageService;
  final PersonEntryEntity? existingEntry;
  final PersonEntryEntity? targetEntry;

  const _SettlePersonSheetContent({
    required this.personName,
    required this.currentNetBalance,
    required this.isDebtSettlement,
    required this.maxSettleableAmount,
    required this.activeAccounts,
    this.imageStorageService,
    this.existingEntry,
    this.targetEntry,
  });

  @override
  State<_SettlePersonSheetContent> createState() =>
      _SettlePersonSheetContentState();
}

class _SettlePersonSheetContentState extends State<_SettlePersonSheetContent> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _amountController;
  late final TextEditingController _trackingController;
  late final TextEditingController _noteController;

  late Jalali _entryDate;
  int? _selectedAccountId;
  String? _existingReceiptPath;
  String? _pickedReceiptPath;
  bool _removeExistingReceipt = false;
  bool _closePeriodAfterSettle = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    final initialAmount = existing?.amount ?? widget.maxSettleableAmount;
    _amountController = TextEditingController(
      text: initialAmount > 0
          ? NumberFormat.decimalPattern().format(initialAmount)
          : '',
    );
    _trackingController = TextEditingController(
      text: existing?.trackingCode ?? '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _entryDate = existing != null
        ? existing.entryJalali
        : JalaliDateUtils.todayJalali();

    if (existing != null) {
      if (existing.linkedAccountId != null &&
          widget.activeAccounts.any((a) => a.id == existing.linkedAccountId)) {
        _selectedAccountId = existing.linkedAccountId;
      }
    } else if (widget.activeAccounts.isNotEmpty) {
      final preferred = widget.activeAccounts
          .where((a) => a.includeInTotal && a.id != null)
          .toList()
        ..sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
      _selectedAccountId = preferred.isNotEmpty
          ? preferred.first.id
          : widget.activeAccounts.first.id;
    }

    _existingReceiptPath = existing?.receiptPath;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _trackingController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int get _parsedAmount => CurrencyFormatter.parse(_amountController.text) ?? 0;

  AccountEntity? get _selectedAccount {
    final id = _selectedAccountId;
    if (id == null) return null;
    for (final acc in widget.activeAccounts) {
      if (acc.id == id) return acc;
    }
    return null;
  }

  void _applyAmount(int amount) {
    final safe = math.max(0, amount);
    setState(() {
      _amountController.text =
          safe > 0 ? NumberFormat.decimalPattern().format(safe) : '';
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
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = _parsedAmount;
    if (amount <= 0) return;

    final type = widget.isDebtSettlement
        ? PersonEntryType.paymentMade
        : PersonEntryType.paymentReceived;

    final remainingAfter = math.max(0, widget.maxSettleableAmount - amount);
    final isFull = remainingAfter == 0;
    final target = widget.targetEntry;
    final defaultTitle = target != null
        ? (widget.isDebtSettlement
            ? (isFull
                ? 'تسویه کامل: ${target.title}'
                : 'تسویه بخشی: ${target.title}')
            : (isFull
                ? 'دریافت کامل: ${target.title}'
                : 'دریافت بخشی: ${target.title}'))
        : (widget.isDebtSettlement
            ? (isFull ? 'تسویه کامل بدهی' : 'تسویه بخشی از بدهی')
            : (isFull ? 'تسویه کامل طلب' : 'دریافت بخشی از طلب'));

    final willZeroPersonBalance = widget.isDebtSettlement
        ? (widget.currentNetBalance + amount == 0)
        : (widget.currentNetBalance - amount == 0);

    Navigator.of(context, rootNavigator: true).pop(
      PersonSettlementFormPayload(
        type: type,
        amount: amount,
        title: widget.existingEntry?.title ?? defaultTitle,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
        entryDate: JalaliDateUtils.epochFromJalali(_entryDate),
        trackingCode: _trackingController.text.trim().isEmpty
            ? null
            : _trackingController.text.trim(),
        localReceiptSourcePath: _pickedReceiptPath,
        removeExistingReceipt: _removeExistingReceipt,
        accountId: _selectedAccountId,
        targetEntryId: target?.id ?? widget.existingEntry?.targetEntryId,
        closePeriodAfterSettle: widget.existingEntry == null &&
            isFull &&
            willZeroPersonBalance &&
            _closePeriodAfterSettle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxAmount = widget.maxSettleableAmount;
    final enteredAmount = _parsedAmount;
    final remainingAfter = math.max(0, maxAmount - enteredAmount);
    final isFullSettlement =
        enteredAmount > 0 && enteredAmount == maxAmount && remainingAfter == 0;
    final willZeroPersonBalance = enteredAmount > 0 &&
        (widget.isDebtSettlement
            ? widget.currentNetBalance + enteredAmount == 0
            : widget.currentNetBalance - enteredAmount == 0);
    final selectedAccount = _selectedAccount;
    final target = widget.targetEntry;

    final statusColor =
        widget.isDebtSettlement ? ContentColor.danger : ContentColor.success;
    final statusBg =
        widget.isDebtSettlement ? BgColor.dangerLight : BgColor.successLight;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiCard.small(
            color: statusBg,
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: BgColor.second,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    widget.isDebtSettlement
                        ? Icons.receipt_long_outlined
                        : Icons.account_balance_wallet_outlined,
                    size: 20,
                    color: widget.isDebtSettlement
                        ? IconColor.danger
                        : IconColor.success,
                  ),
                ),
                const UiSpace.horizontal(space: Space.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiText.caption(
                        text: target != null
                            ? 'مانده مورد «${target.title}» (${widget.personName})'
                            : (widget.isDebtSettlement
                                ? 'مانده بدهی فعلی به ${widget.personName}'
                                : 'مانده طلب فعلی از ${widget.personName}'),
                        color: ContentColor.second,
                        maxLines: 2,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                      const UiSpace.vertical(space: Space.s4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: UiText.t2(
                          text: CurrencyFormatter.format(maxAmount),
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const UiSpace.vertical(space: Space.s12),
          AmountTextFieldWidget(
            controller: _amountController,
            label: AppStrings.personSettleAmountLabel,
            requiredField: true,
            showRialToTomanButton: true,
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final base = Validators.positiveAmount(value);
              if (base != null) return base;
              final parsed = CurrencyFormatter.parse(value ?? '') ?? 0;
              if (maxAmount > 0 && parsed > maxAmount) {
                return widget.isDebtSettlement
                    ? 'مبلغ تسویه نمی‌تواند بیشتر از مانده بدهی (${CurrencyFormatter.format(maxAmount)}) باشد'
                    : 'مبلغ تسویه نمی‌تواند بیشتر از مانده طلب (${CurrencyFormatter.format(maxAmount)}) باشد';
              }
              return null;
            },
          ),
          if (maxAmount > 0) ...[
            const UiSpace.vertical(space: Space.s8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: enteredAmount == maxAmount
                      ? BgColor.primary
                      : BgColor.second,
                  side: BorderSide(
                    color: enteredAmount == maxAmount
                        ? BorderColor.primary
                        : BorderColor.first,
                  ),
                  label: UiText.caption(
                    text: AppStrings.personSettleFullChip,
                    color: enteredAmount == maxAmount
                        ? ContentColor.onPrimary
                        : ContentColor.first,
                  ),
                  onPressed: () => _applyAmount(maxAmount),
                ),
                if (maxAmount >= 2)
                  ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: BgColor.second,
                    side: BorderSide(color: BorderColor.first),
                    label: UiText.caption(
                      text: AppStrings.personSettleHalfChip,
                      color: ContentColor.first,
                    ),
                    onPressed: () => _applyAmount(maxAmount ~/ 2),
                  ),
              ],
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          FieldLabelWidget(
            text: widget.isDebtSettlement
                ? AppStrings.personSettleSourceAccountLabel
                : AppStrings.personSettleDestAccountLabel,
          ),
          UiDropdown<int?>(
            initialValue: _selectedAccountId,
            items: [
              const DropdownMenuEntry<int?>(
                value: null,
                label: AppStrings.personSettleNoAccountOption,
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
          if (widget.activeAccounts.isEmpty) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.tiny(
              text:
                  'حساب بانکی فعالی ثبت نشده است؛ تسویه فقط در دفتر معین شخص اعمال می‌شود.',
              color: ContentColor.second,
              maxLines: 2,
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          // Live impact preview card
          UiCard.small(
            color: BgColor.infoLight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 16,
                      color: IconColor.info,
                    ),
                    const UiSpace.horizontal(space: Space.s4),
                    Expanded(
                      child: UiText.caption(
                        text: 'تاثیر لحظه‌ای در محاسبات',
                        color: ContentColor.info,
                      ),
                    ),
                  ],
                ),
                const UiSpace.vertical(space: Space.s6),
                Row(
                  children: [
                    Expanded(
                      child: UiText.tiny(
                        text: widget.isDebtSettlement
                            ? 'مانده بدهی پس از تسویه:'
                            : 'مانده طلب پس از تسویه:',
                        color: ContentColor.second,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: UiText.caption(
                          text: enteredAmount <= 0
                              ? CurrencyFormatter.format(maxAmount)
                              : remainingAfter == 0
                                  ? 'تسویه کامل (۰)'
                                  : CurrencyFormatter.format(remainingAfter),
                          color: remainingAfter == 0 && enteredAmount > 0
                              ? ContentColor.success
                              : ContentColor.first,
                        ),
                      ),
                    ),
                  ],
                ),
                const UiSpace.vertical(space: Space.s4),
                UiText.tiny(
                  text: selectedAccount != null
                      ? (widget.isDebtSettlement
                          ? 'مبلغ ${CurrencyFormatter.format(enteredAmount)} از موجودی «${selectedAccount.name}» کسر و هم‌زمان در «مبلغ آزاد قابل خرج» و بدهی اشخاص اعمال می‌شود.'
                          : 'مبلغ ${CurrencyFormatter.format(enteredAmount)} به موجودی «${selectedAccount.name}» واریز و هم‌زمان در «مبلغ آزاد قابل خرج» و طلب اشخاص اعمال می‌شود.')
                      : 'بدون تغییر در حساب‌های بانکی؛ تنها مانده حساب با ${widget.personName} به‌روزرسانی می‌شود.',
                  color: ContentColor.second,
                  maxLines: 3,
                ),
              ],
            ),
          ),
          if (widget.existingEntry == null &&
              isFullSettlement &&
              willZeroPersonBalance) ...[
            const UiSpace.vertical(space: Space.s10),
            UiCheckbox.single(
              child: UiCheckboxButton(
                value: _closePeriodAfterSettle,
                onChanged: (v) =>
                    setState(() => _closePeriodAfterSettle = v ?? false),
                child: Expanded(
                  child: UiText.t6(
                    text: AppStrings.personSettleClosePeriodOption,
                    color: ContentColor.first,
                    maxLines: 2,
                  ),
                ),
              ),
            ),
          ],
          const UiSpace.vertical(space: Space.s12),
          JalaliDatePickerFieldWidget(
            title: AppStrings.personSettleDateLabel,
            selectedDate: _entryDate,
            onChanged: (d) => setState(() => _entryDate = d),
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
            _SettleReceiptPreview(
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
                return _SettleReceiptPreview(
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
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: UiText.t5(
                      text: widget.isDebtSettlement
                          ? AppStrings.personSettleDebtAction
                          : AppStrings.personSettleReceivableAction,
                      color: ContentColor.onPrimary,
                      maxLines: 1,
                    ),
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

class _SettleReceiptPreview extends StatelessWidget {
  final File file;
  final VoidCallback onRemove;

  const _SettleReceiptPreview({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            file,
            height: 110,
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
