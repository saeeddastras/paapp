import 'package:flutter/material.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/sms_sync/domain/services/iranian_bank_sms_parser.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

Future<List<TargetedSmsAccountInput>?> showTargetedSmsAccountsSheet({
  required BuildContext context,
}) {
  return UiBottomSheet(
    context,
    title: AppStrings.targetedAccountsSheetTitle,
    showClose: true,
    content: const _TargetedSmsAccountsSheetContent(),
  ).show<List<TargetedSmsAccountInput>>();
}

class _DraftEntry {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController cardController = TextEditingController();
  final TextEditingController accountIdController = TextEditingController();
  String? bankKey;

  void dispose() {
    nameController.dispose();
    cardController.dispose();
    accountIdController.dispose();
  }
}

class _TargetedSmsAccountsSheetContent extends StatefulWidget {
  const _TargetedSmsAccountsSheetContent();

  @override
  State<_TargetedSmsAccountsSheetContent> createState() =>
      _TargetedSmsAccountsSheetContentState();
}

class _TargetedSmsAccountsSheetContentState
    extends State<_TargetedSmsAccountsSheetContent> {
  final List<_DraftEntry> _drafts = [_DraftEntry()];
  String? _validationError;

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _addDraft() {
    setState(() {
      _drafts.add(_DraftEntry());
      _validationError = null;
    });
  }

  void _removeDraft(int index) {
    if (_drafts.length <= 1) return;
    setState(() {
      final removed = _drafts.removeAt(index);
      removed.dispose();
      _validationError = null;
    });
  }

  void _submit() {
    final result = <TargetedSmsAccountInput>[];

    for (final draft in _drafts) {
      final bank = IranianBankSmsParser.findBankByKey(draft.bankKey);
      final normalizedCard =
          IranianBankSmsParser.normalizeCardNumberInput(draft.cardController.text);
      final normalizedAccId =
          IranianBankSmsParser.normalizeAccountIdentifierInput(
        draft.accountIdController.text,
      );

      if (bank == null && normalizedCard == null && normalizedAccId == null) {
        setState(() {
          _validationError = AppStrings.targetedDraftValidationError;
        });
        return;
      }

      var resolvedName = draft.nameController.text.trim();
      if (resolvedName.isEmpty) {
        final digitsOnlyCard =
            IranianBankSmsParser.normalizeDigits(normalizedCard ?? '')
                .replaceAll(RegExp(r'[^0-9]'), '');
        final cardLast4 = digitsOnlyCard.length >= 4
            ? digitsOnlyCard.substring(digitsOnlyCard.length - 4)
            : null;
        final suffix = cardLast4 ?? normalizedAccId;
        final baseName = bank?.displayName ?? 'حساب بانکی';
        resolvedName = suffix != null
            ? '$baseName (${CurrencyFormatter.toPersianDigits(suffix)})'
            : baseName;
      }

      result.add(
        TargetedSmsAccountInput(
          name: resolvedName,
          bankKey: bank?.bankKey,
          cardNumber: normalizedCard,
          accountIdentifier: normalizedAccId,
          colorHex: bank?.colorHex ?? '#1E88E5',
          includeInTotal: true,
        ),
      );
    }

    Navigator.of(context, rootNavigator: true).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final banks = IranianBankSmsParser.supportedBanks;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        UiText.caption(
          text: AppStrings.targetedAccountsSheetDesc,
          color: ContentColor.second,
        ),
        const UiSpace.vertical(space: Space.s12),
        for (var i = 0; i < _drafts.length; i++) ...[
          _DraftAccountCard(
            index: i,
            draft: _drafts[i],
            banks: banks,
            canRemove: _drafts.length > 1,
            onRemove: () => _removeDraft(i),
            onBankChanged: (key) {
              setState(() {
                _drafts[i].bankKey = key;
                _validationError = null;
              });
            },
          ),
          const UiSpace.vertical(space: Space.s8),
        ],
        UiOutlinedButton(
          size: UiSize.medium,
          expanded: true,
          onPressed: _addDraft,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: IconColor.primary),
              const UiSpace.horizontal(space: Space.s6),
              Flexible(
                child: UiText.t5(
                  text: AppStrings.addAnotherAccountDraft,
                  color: ContentColor.primary,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        if (_validationError != null) ...[
          const UiSpace.vertical(space: Space.s8),
          UiText.caption(
            text: _validationError!,
            color: ContentColor.danger,
          ),
        ],
        const UiSpace.vertical(space: Space.s16),
        UiFilledButton(
          expanded: true,
          onPressed: _submit,
          child: UiText.t4(
            text: AppStrings.saveAndFindInSms,
            color: ContentColor.onPrimary,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _DraftAccountCard extends StatelessWidget {
  final int index;
  final _DraftEntry draft;
  final List<BankCatalogItem> banks;
  final bool canRemove;
  final VoidCallback onRemove;
  final ValueChanged<String?> onBankChanged;

  const _DraftAccountCard({
    required this.index,
    required this.draft,
    required this.banks,
    required this.canRemove,
    required this.onRemove,
    required this.onBankChanged,
  });

  @override
  Widget build(BuildContext context) {
    final indexFa = CurrencyFormatter.toPersianDigits('${index + 1}');

    return UiCard.medium(
      color: BgColor.third,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: UiText.t4(
                  text: 'حساب $indexFa',
                  color: ContentColor.first,
                ),
              ),
              if (canRemove)
                IconButton(
                  onPressed: onRemove,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  visualDensity: VisualDensity.compact,
                  tooltip: AppStrings.delete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: IconColor.danger,
                  ),
                ),
            ],
          ),
          const UiSpace.vertical(space: Space.s8),
          const FieldLabelWidget(text: AppStrings.accountBankLabel),
          DropdownButtonFormField<String?>(
            initialValue: draft.bankKey,
            isExpanded: true,
            dropdownColor: BgColor.second,
            decoration: InputDecoration(
              filled: true,
              fillColor: BgColor.second,
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 10,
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
            onChanged: onBankChanged,
          ),
          const UiSpace.vertical(space: Space.s8),
          UiTextField(
            controller: draft.cardController,
            title: 'شماره کارت یا ۴ رقم آخر',
            hint: AppStrings.accountCardHint,
            keyboardType: TextInputType.number,
            maxLength: 16,
          ),
          const UiSpace.vertical(space: Space.s8),
          UiTextField(
            controller: draft.accountIdController,
            title: AppStrings.accountIdentifierLabel,
            hint: AppStrings.accountIdentifierHint,
            keyboardType: TextInputType.text,
          ),
          const UiSpace.vertical(space: Space.s8),
          UiTextField(
            controller: draft.nameController,
            title: 'نام دلخواه (اختیاری)',
            hint: 'مثلاً: کارت حقوق یا پس‌انداز',
          ),
        ],
      ),
    );
  }
}
