import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/features/installments/domain/services/installment_plan_sanitizer.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class SerialChequeEntryItem {
  final int keyId;
  final int installmentNumber;
  final int amount;
  final int dueDateEpoch;
  final bool isSettled;
  final String? initialSayadiId;

  const SerialChequeEntryItem({
    required this.keyId,
    required this.installmentNumber,
    required this.amount,
    required this.dueDateEpoch,
    required this.isSettled,
    this.initialSayadiId,
  });
}

Future<Map<int, String?>?> showSerialChequesSheet({
  required BuildContext context,
  required List<SerialChequeEntryItem> items,
}) async {
  return UiBottomSheet(
    context,
    title: AppStrings.serialChequesTitle,
    description:
        'شناسه ۱۶ رقمی صیادی هر برگ چک را وارد کنید یا از کلیپ‌بورد یک‌جا بچسبانید.',
    showClose: true,
    content: _SerialChequesSheetContent(items: items),
  ).show<Map<int, String?>>();
}

class _SerialChequesSheetContent extends StatefulWidget {
  final List<SerialChequeEntryItem> items;

  const _SerialChequesSheetContent({required this.items});

  @override
  State<_SerialChequesSheetContent> createState() =>
      _SerialChequesSheetContentState();
}

class _SerialChequesSheetContentState
    extends State<_SerialChequesSheetContent> {
  late final Map<int, TextEditingController> _controllers;
  bool _onlyOpen = true;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final hasOpen = widget.items.any((e) => !e.isSettled);
    _onlyOpen = hasOpen && widget.items.any((e) => e.isSettled);
    _controllers = {
      for (final item in widget.items)
        item.keyId: TextEditingController(text: item.initialSayadiId ?? ''),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<SerialChequeEntryItem> get _visibleItems {
    if (!_onlyOpen) return widget.items;
    return widget.items.where((e) => !e.isSettled).toList(growable: false);
  }

  int get _filledCount {
    var count = 0;
    for (final item in widget.items) {
      final norm = InstallmentPlanSanitizer.normalizeSayadiId(
        _controllers[item.keyId]?.text,
      );
      if (norm != null && norm.isNotEmpty) {
        count++;
      }
    }
    return count;
  }

  Future<void> _pasteBatchFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final ascii = CurrencyFormatter.toEnglishDigits(raw);
    final matches = RegExp(r'\d{16}')
        .allMatches(ascii.replaceAll(RegExp(r'[\-_]'), ''))
        .map((m) => m.group(0)!)
        .toList();

    if (matches.isEmpty) {
      UiSnackBar.showInfo(
        'شناسه ۱۶ رقمی در متن کلیپ‌بورد پیدا نشد',
        delay: 80,
      );
      return;
    }

    final targets = _visibleItems;
    var applied = 0;
    for (final item in targets) {
      if (applied >= matches.length) break;
      final ctrl = _controllers[item.keyId]!;
      if (ctrl.text.trim().isEmpty) {
        ctrl.text = matches[applied];
        applied++;
      }
    }
    // If all visible targets were already filled, overwrite sequentially from start.
    if (applied == 0) {
      for (var i = 0; i < targets.length && i < matches.length; i++) {
        _controllers[targets[i].keyId]!.text = matches[i];
        applied++;
      }
    }

    setState(() {
      _validationError = null;
    });
    UiSnackBar.showSuccess(
      '${JalaliDateUtils.toPersianDigits(applied.toString())} شناسه صیادی جایگذاری شد',
      delay: 80,
    );
  }

  void _clearVisible() {
    for (final item in _visibleItems) {
      _controllers[item.keyId]?.clear();
    }
    setState(() {
      _validationError = null;
    });
  }

  void _submit() {
    final result = <int, String?>{};
    final seen = <String, int>{};

    for (final item in widget.items) {
      final raw = _controllers[item.keyId]?.text;
      final norm = InstallmentPlanSanitizer.normalizeSayadiId(raw);
      if (norm != null) {
        if (!InstallmentPlanSanitizer.isValidSayadiId(norm)) {
          setState(() {
            _validationError =
                'شناسه صیادی قسط ${JalaliDateUtils.toPersianDigits(item.installmentNumber.toString())} باید دقیقاً ۱۶ رقم باشد.';
          });
          return;
        }
        final prevNum = seen[norm];
        if (prevNum != null) {
          setState(() {
            _validationError =
                'شناسه صیادی قسط ${JalaliDateUtils.toPersianDigits(item.installmentNumber.toString())} با قسط ${JalaliDateUtils.toPersianDigits(prevNum.toString())} تکراری است.';
          });
          return;
        }
        seen[norm] = item.installmentNumber;
      }
      result[item.keyId] = norm;
    }

    Navigator.of(context, rootNavigator: true).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final hasSettled = widget.items.any((e) => e.isSettled);
    final hasOpen = widget.items.any((e) => !e.isSettled);
    final visible = _visibleItems;
    final totalFa = JalaliDateUtils.toPersianDigits('${widget.items.length}');
    final filledFa = JalaliDateUtils.toPersianDigits('$_filledCount');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top status + tools bar
        Container(
          padding: const EdgeInsetsDirectional.all(10),
          decoration: BoxDecoration(
            color: BgColor.third,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: BorderColor.first),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 16,
                    color: IconColor.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: UiText.caption(
                      text: '$filledFa از $totalFa چک ثبت شده',
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_filledCount > 0)
                    TextButton(
                      onPressed: _clearVisible,
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: UiText.caption(
                        text: 'پاک کردن',
                        color: ContentColor.danger,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    avatar: Icon(
                      Icons.content_paste_go_rounded,
                      size: 16,
                      color: IconColor.primary,
                    ),
                    label: UiText.caption(
                      text: 'چسباندن دسته‌جمعی',
                      color: ContentColor.primary,
                    ),
                    backgroundColor: BgColor.primaryLight,
                    side: BorderSide(color: BorderColor.primary),
                    onPressed: _pasteBatchFromClipboard,
                  ),
                  if (hasSettled && hasOpen)
                    FilterChip(
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      label: UiText.caption(
                        text: 'فقط اقساط باز',
                        color: _onlyOpen
                            ? ContentColor.onPrimary
                            : ContentColor.first,
                      ),
                      selected: _onlyOpen,
                      selectedColor: BgColor.primary,
                      backgroundColor: BgColor.second,
                      checkmarkColor: ContentColor.onPrimary,
                      onSelected: (v) => setState(() => _onlyOpen = v),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (_validationError != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsetsDirectional.all(10),
            decoration: BoxDecoration(
              color: BgColor.dangerLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: UiText.caption(
              text: _validationError!,
              color: ContentColor.danger,
            ),
          ),
        ],
        const SizedBox(height: 12),

        // Installment Sayadi inputs
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 360),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = visible[index];
              final ctrl = _controllers[item.keyId]!;
              final isLast = index == visible.length - 1;
              final numFa = JalaliDateUtils.toPersianDigits(
                '${item.installmentNumber}',
              );

              return Container(
                padding: const EdgeInsetsDirectional.all(10),
                decoration: BoxDecoration(
                  color: BgColor.third,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: BorderColor.first),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: item.isSettled
                                ? BgColor.successLight
                                : BgColor.primaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: UiText.caption(
                            text: 'قسط $numFa',
                            color: item.isSettled
                                ? ContentColor.success
                                : ContentColor.primary,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: UiText.caption(
                            text: JalaliDateUtils.formatEpoch(
                              item.dueDateEpoch,
                            ),
                            color: ContentColor.second,
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: UiText.caption(
                              text: CurrencyFormatter.format(item.amount),
                              color: ContentColor.first,
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: ctrl,
                      builder: (context, val, _) {
                        final norm = InstallmentPlanSanitizer.normalizeSayadiId(
                          val.text,
                        );
                        final len = norm?.length ?? 0;
                        final valid = len == 16;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            UiTextField(
                              controller: ctrl,
                              hint: 'شناسه ۱۶ رقمی صیادی',
                              keyboardType: TextInputType.number,
                              textInputAction: isLast
                                  ? TextInputAction.done
                                  : TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9۰-۹٠-٩]'),
                                ),
                                LengthLimitingTextInputFormatter(16),
                              ],
                              onChanged: (_) {
                                if (_validationError != null) {
                                  setState(() => _validationError = null);
                                }
                              },
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: UiText.tiny(
                                text: valid
                                    ? '✓ ۱۶ رقم کامل'
                                    : '${JalaliDateUtils.toPersianDigits('$len')}/۱۶ رقم',
                                color: valid
                                    ? ContentColor.success
                                    : len > 0
                                        ? ContentColor.warning
                                        : ContentColor.third,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: UiOutlinedButton(
                size: UiSize.medium,
                expanded: true,
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).pop(),
                child: UiText.t5(
                  text: AppStrings.cancel,
                  color: ContentColor.primary,
                  maxLines: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: UiFilledButton(
                size: UiSize.medium,
                expanded: true,
                onPressed: _submit,
                child: UiText.t5(
                  text: AppStrings.save,
                  color: ContentColor.onPrimary,
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
