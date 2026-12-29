import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_checkbox.dart';
import 'package:ui_kit/widgets/ui_checkbox_button.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class AccountFormPayload {
  final String name;
  final String? bankKey;
  final String? cardNumber;
  final String? accountIdentifier;
  final int balance;
  final String colorHex;
  final bool includeInTotal;
  final bool syncFromSms;

  const AccountFormPayload({
    required this.name,
    this.bankKey,
    this.cardNumber,
    this.accountIdentifier,
    required this.balance,
    this.colorHex = '#1E88E5',
    required this.includeInTotal,
    this.syncFromSms = false,
  });
}

Future<AccountFormPayload?> showAccountFormSheet({
  required BuildContext context,
  AccountEntity? initialAccount,
}) {
  final isEditing = initialAccount != null;
  return UiBottomSheet(
    context,
    title: isEditing ? AppStrings.editAccountTitle : AppStrings.addAccountTitle,
    showClose: true,
    content: _AccountFormSheetContent(initialAccount: initialAccount),
  ).show<AccountFormPayload>();
}

class _AccountFormSheetContent extends StatefulWidget {
  final AccountEntity? initialAccount;

  const _AccountFormSheetContent({this.initialAccount});

  @override
  State<_AccountFormSheetContent> createState() =>
      _AccountFormSheetContentState();
}

class _AccountFormSheetContentState extends State<_AccountFormSheetContent> {
  late final TextEditingController _nameController;
  late final TextEditingController _cardController;
  late final TextEditingController _accountIdController;
  late final TextEditingController _balanceController;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  String? _selectedBankKey;
  late String _colorHex;
  late bool _includeInTotal;
  late bool _syncFromSms;
  bool _userToggledSync = false;
  String? _syncValidationError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialAccount;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _cardController = TextEditingController(text: initial?.cardNumber ?? '');
    _accountIdController = TextEditingController(
      text: initial?.accountIdentifier ?? '',
    );
    _balanceController = TextEditingController(
      text: initial != null
          ? NumberFormat.decimalPattern().format(initial.currentBalance)
          : '0',
    );
    final initialBank = IranianBankSmsParser.findBankByKey(initial?.bankKey);
    _selectedBankKey = initialBank?.bankKey;
    _colorHex = initial?.colorHex ?? initialBank?.colorHex ?? '#1E88E5';
    _includeInTotal = initial?.includeInTotal ?? true;
    _syncFromSms = initial?.syncFromSms ?? false;
    _userToggledSync = initial != null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cardController.dispose();
    _accountIdController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _maybeAutoEnableSync() {
    if (_userToggledSync) return;
    final hasCard =
        IranianBankSmsParser.normalizeCardNumberInput(_cardController.text) !=
            null;
    final hasAccId = IranianBankSmsParser.normalizeAccountIdentifierInput(
          _accountIdController.text,
        ) !=
        null;
    final hasBank = _selectedBankKey != null;
    final shouldSync = hasBank || hasCard || hasAccId;
    if (_syncFromSms != shouldSync) {
      setState(() {
        _syncFromSms = shouldSync;
        _syncValidationError = null;
      });
    }
  }

  void _onBankChanged(String? bankKey) {
    final bank = IranianBankSmsParser.findBankByKey(bankKey);
    setState(() {
      _selectedBankKey = bank?.bankKey;
      if (bank != null) {
        _colorHex = bank.colorHex;
        if (_nameController.text.trim().isEmpty) {
          _nameController.text = bank.displayName;
        }
      }
      _syncValidationError = null;
    });
    _maybeAutoEnableSync();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final balance = CurrencyFormatter.parse(_balanceController.text) ?? 0;
    final normalizedCard =
        IranianBankSmsParser.normalizeCardNumberInput(_cardController.text);
    final normalizedAccId =
        IranianBankSmsParser.normalizeAccountIdentifierInput(
      _accountIdController.text,
    );

    if (_syncFromSms &&
        _selectedBankKey == null &&
        normalizedCard == null &&
        normalizedAccId == null) {
      setState(() {
        _syncValidationError = AppStrings.accountSyncCriteriaRequiredError;
      });
      return;
    }

    Navigator.of(context, rootNavigator: true).pop(
      AccountFormPayload(
        name: _nameController.text.trim(),
        bankKey: _selectedBankKey,
        cardNumber: normalizedCard,
        accountIdentifier: normalizedAccId,
        balance: balance,
        colorHex: _colorHex,
        includeInTotal: _includeInTotal,
        syncFromSms: _syncFromSms,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final banks = IranianBankSmsParser.supportedBanks;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const FieldLabelWidget(
            text: 'نام حساب / بانک',
            requiredField: true,
          ),
          UiTextField(
            controller: _nameController,
            hint: 'مثلاً: بانک ملت - حقوق',
            validator: Validators.requiredText,
          ),
          const UiSpace.vertical(space: Space.s12),
          const FieldLabelWidget(text: AppStrings.accountBankLabel),
          DropdownButtonFormField<String?>(
            initialValue: _selectedBankKey,
            isExpanded: true,
            dropdownColor: BgColor.second,
            decoration: InputDecoration(
              filled: true,
              fillColor: BgColor.second,
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: BorderColor.first),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: BorderColor.first),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: BorderColor.inputFill, width: 1.5),
              ),
            ),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: UiText.subtitle(
                  text: AppStrings.accountBankSelectHint,
                  color: ContentColor.second,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
              ...banks.map(
                (bank) => DropdownMenuItem<String?>(
                  value: bank.bankKey,
                  child: UiText.subtitle(
                    text: bank.displayName,
                    color: ContentColor.first,
                    maxLines: 1,
                    textOverflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
            onChanged: _onBankChanged,
          ),
          const UiSpace.vertical(space: Space.s12),
          UiTextField(
            controller: _cardController,
            title: 'شماره کارت یا ۴ رقم آخر',
            hint: AppStrings.accountCardHint,
            keyboardType: TextInputType.number,
            maxLength: 16,
            onChanged: (_) => _maybeAutoEnableSync(),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return null;
              if (IranianBankSmsParser.normalizeCardNumberInput(text) == null) {
                return 'حداقل ۴ رقم آخر شماره کارت را وارد کنید';
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s12),
          UiTextField(
            controller: _accountIdController,
            title: AppStrings.accountIdentifierLabel,
            hint: AppStrings.accountIdentifierHint,
            keyboardType: TextInputType.text,
            onChanged: (_) => _maybeAutoEnableSync(),
            validator: (value) {
              final text = (value ?? '').trim();
              if (text.isEmpty) return null;
              if (IranianBankSmsParser.normalizeAccountIdentifierInput(text) ==
                  null) {
                return 'حداقل ۴ رقم از شماره حساب را وارد کنید';
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s12),
          AmountTextFieldWidget(
            controller: _balanceController,
            label: 'موجودی فعلی',
            requiredField: true,
            validator: (v) {
              final parsed = CurrencyFormatter.parse(v ?? '');
              if (parsed == null || parsed < 0) {
                return AppStrings.invalidAmountError;
              }
              return null;
            },
          ),
          const UiSpace.vertical(space: Space.s12),
          UiCheckbox.single(
            child: UiCheckboxButton(
              value: _syncFromSms,
              onChanged: (val) => setState(() {
                _userToggledSync = true;
                _syncFromSms = val ?? false;
                _syncValidationError = null;
              }),
              child: Expanded(
                child: UiText.subtitle(
                  text: AppStrings.accountSyncFromSmsLabel,
                  color: ContentColor.second,
                ),
              ),
            ),
          ),
          if (_syncValidationError != null) ...[
            const UiSpace.vertical(space: Space.s4),
            UiText.caption(
              text: _syncValidationError!,
              color: ContentColor.danger,
            ),
          ],
          const UiSpace.vertical(space: Space.s8),
          UiCheckbox.single(
            child: UiCheckboxButton(
              value: _includeInTotal,
              onChanged: (val) =>
                  setState(() => _includeInTotal = val ?? true),
              child: Expanded(
                child: UiText.subtitle(
                  text: AppStrings.accountIncludeInTotalLabel,
                  color: ContentColor.second,
                ),
              ),
            ),
          ),
          const UiSpace.vertical(space: Space.s16),
          UiFilledButton(
            expanded: true,
            onPressed: _submit,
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
