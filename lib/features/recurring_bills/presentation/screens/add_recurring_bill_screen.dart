import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/utils/validators.dart';
import 'package:paapp/core/widgets/amount_text_field_widget.dart';
import 'package:paapp/core/widgets/field_label_widget.dart';
import 'package:paapp/core/widgets/jalali_date_picker_field_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/add_recurring_bill_controller.dart';
import 'package:paapp/features/recurring_bills/presentation/utils/recurring_bill_ui.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_button_state.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class AddRecurringBillScreen extends GetView<AddRecurringBillController> {
  const AddRecurringBillScreen({super.key});

  Future<void> _onSubmit() async {
    final res = await controller.submit();
    if (res == null) return;
    switch (res) {
      case Success():
        Get.back(result: true);
        UiSnackBar.showSuccess(
          controller.isEditMode
              ? AppStrings.billUpdateSuccess
              : AppStrings.billCreateSuccess,
          delay: 180,
        );
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: controller.isEditMode
              ? AppStrings.editRecurringBillTitle
              : AppStrings.addRecurringBillTitle,
        ),
        body: UiContentArea(
          hasScroll: true,
          child: Form(
            key: controller.formKey,
            child: ListView(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
              children: [
                _SectionCardWidget(
                  title: AppStrings.billKindLabel,
                  icon: Icons.category_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(() {
                        final active = controller.billKind.value;
                        return Column(
                          children: RecurringBillKind.values.map((kind) {
                            final selected = kind == active;
                            final bg = selected
                                ? RecurringBillUi.bgColor(kind)
                                : BgColor.third;
                            final iconColor = selected
                                ? RecurringBillUi.iconColor(kind)
                                : IconColor.second;
                            final border = selected
                                ? RecurringBillUi.iconColor(kind)
                                : BorderColor.first;

                            return Padding(
                              padding: const EdgeInsetsDirectional.only(
                                bottom: 8,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => controller.selectKind(kind),
                                child: Container(
                                  padding: const EdgeInsetsDirectional.all(10),
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: border,
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        RecurringBillUi.iconFor(kind),
                                        size: 21,
                                        color: iconColor,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            UiText.t5(
                                              text: kind.label,
                                              color: ContentColor.first,
                                              maxLines: 1,
                                              textOverflow:
                                                  TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            UiText.tiny(
                                              text: kind.shortDescription,
                                              color: ContentColor.second,
                                              maxLines: 1,
                                              textOverflow:
                                                  TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (selected)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 20,
                                          color: iconColor,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      }),
                      Obx(() {
                        final kind = controller.billKind.value;
                        if (controller.isEditMode ||
                            kind.suggestedTitles.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const FieldLabelWidget(text: 'پیشنهاد سریع عنوان'),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: kind.suggestedTitles.map((title) {
                                return ActionChip(
                                  label: UiText.caption(
                                    text: title,
                                    color: ContentColor.primary,
                                  ),
                                  backgroundColor: BgColor.primaryLight,
                                  side: BorderSide(
                                    color: BorderColor.primary
                                        .withValues(alpha: 0.35),
                                  ),
                                  onPressed: () =>
                                      controller.applySuggestedTitle(title),
                                );
                              }).toList(),
                            ),
                            const UiSpace.vertical(space: Space.s8),
                          ],
                        );
                      }),
                      const FieldLabelWidget(
                        text: AppStrings.billTitleLabel,
                        requiredField: true,
                      ),
                      UiTextField(
                        controller: controller.titleController,
                        hint: AppStrings.billTitleHint,
                        validator: Validators.requiredText,
                      ),
                      Obx(() {
                        final kind = controller.billKind.value;
                        if (!kind.supportsIdentifier) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const UiSpace.vertical(space: Space.s12),
                            FieldLabelWidget(
                              text: kind.identifierLabel,
                              optionalText: AppStrings.optional,
                            ),
                            UiTextField(
                              controller: controller.identifierController,
                              hint: AppStrings.billIdentifierHint,
                              keyboardType: TextInputType.text,
                            ),
                          ],
                        );
                      }),
                      const UiSpace.vertical(space: Space.s12),
                      const FieldLabelWidget(
                        text: AppStrings.billCategoryLabel,
                        optionalText: AppStrings.optional,
                      ),
                      Obx(() {
                        final cats = controller.expenseCategories;
                        return UiDropdown<int?>(
                          initialValue: controller.selectedCategoryId.value,
                          items: [
                            const DropdownMenuEntry<int?>(
                              value: null,
                              label: 'بدون دسته‌بندی',
                            ),
                            ...cats.map(
                              (c) => DropdownMenuEntry<int?>(
                                value: c.id,
                                label: c.name,
                              ),
                            ),
                          ],
                          onSelected: controller.setCategoryId,
                        );
                      }),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),
                _SectionCardWidget(
                  title: 'مبلغ و چرخه تکرار',
                  icon: Icons.payments_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(
                        () => SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: controller.isVariableAmount.value,
                          title: UiText.t5(
                            text: AppStrings.billVariableAmountLabel,
                            color: ContentColor.first,
                          ),
                          onChanged: (v) =>
                              controller.isVariableAmount.value = v,
                        ),
                      ),
                      Obx(() {
                        final isVar = controller.isVariableAmount.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AmountTextFieldWidget(
                              controller: controller.amountController,
                              label: isVar
                                  ? AppStrings.billEstimatedAmountLabel
                                  : AppStrings.billDefaultAmountLabel,
                              requiredField: !isVar,
                              showRialToTomanButton: true,
                              validator: (v) {
                                if (isVar) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  final parsed = CurrencyFormatter.parse(v);
                                  if (parsed == null || parsed < 0) {
                                    return AppStrings.invalidAmountError;
                                  }
                                  return null;
                                }
                                return Validators.positiveAmount(v);
                              },
                            ),
                            if (isVar) ...[
                              const UiSpace.vertical(space: Space.s8),
                              UiMessageBox.ghost(
                                type: MessageBoxType.info,
                                title: 'برآورد هزینه متغیر',
                                content: AppStrings.billVariableAmountHint,
                              ),
                            ],
                          ],
                        );
                      }),
                      const UiSpace.vertical(space: Space.s12),
                      const FieldLabelWidget(
                        text: AppStrings.billCycleLabel,
                        requiredField: true,
                      ),
                      Obx(() {
                        final activeCycle = controller.billingCycle.value;
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: BillingCycle.values.map((cycle) {
                            final selected = cycle == activeCycle;
                            return ChoiceChip(
                              label: UiText.caption(
                                text: cycle.label,
                                color: selected
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              selected: selected,
                              selectedColor: BgColor.primary,
                              backgroundColor: BgColor.third,
                              onSelected: (_) =>
                                  controller.setBillingCycle(cycle),
                            );
                          }).toList(),
                        );
                      }),
                      const UiSpace.vertical(space: Space.s12),
                      const FieldLabelWidget(
                        text: AppStrings.billDueDayLabel,
                        requiredField: true,
                      ),
                      UiTextField(
                        controller: controller.dueDayController,
                        hint: 'عدد بین ۱ تا ۳۱',
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          final day = int.tryParse(
                            CurrencyFormatter.toEnglishDigits(v ?? '').trim(),
                          );
                          if (day == null || day < 1 || day > 31) {
                            return 'روز سررسید باید بین ۱ تا ۳۱ باشد';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),
                _SectionCardWidget(
                  title: 'تاریخ‌ها و ماه‌های فعال',
                  icon: Icons.event_repeat_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(
                        () => JalaliDatePickerFieldWidget(
                          title: AppStrings.billStartDateLabel,
                          selectedDate: controller.startJalali.value,
                          onChanged: controller.setStartJalali,
                        ),
                      ),
                      const UiSpace.vertical(space: Space.s8),
                      Obx(
                        () => SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: controller.hasEndDate.value,
                          title: UiText.t5(
                            text: AppStrings.billHasEndDateLabel,
                            color: ContentColor.first,
                          ),
                          onChanged: (v) => controller.hasEndDate.value = v,
                        ),
                      ),
                      Obx(() {
                        if (!controller.hasEndDate.value) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            JalaliDatePickerFieldWidget(
                              title: AppStrings.billEndDateLabel,
                              selectedDate: controller.endJalali.value,
                              onChanged: controller.setEndJalali,
                            ),
                            const UiSpace.vertical(space: Space.s10),
                            const FieldLabelWidget(
                              text: AppStrings.billRenewalReminderLabel,
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [null, 7, 15, 30].map((days) {
                                final selected =
                                    controller.renewalReminderDays.value ==
                                    days;
                                final label = days == null
                                    ? 'بدون یادآور'
                                    : '${JalaliDateUtils.toPersianDigits('$days')} روز قبل';
                                return ChoiceChip(
                                  label: UiText.caption(
                                    text: label,
                                    color: selected
                                        ? ContentColor.onPrimary
                                        : ContentColor.first,
                                  ),
                                  selected: selected,
                                  selectedColor: BgColor.primary,
                                  backgroundColor: BgColor.third,
                                  onSelected: (_) =>
                                      controller.renewalReminderDays.value =
                                          days,
                                );
                              }).toList(),
                            ),
                          ],
                        );
                      }),
                      const UiSpace.vertical(space: Space.s12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const FieldLabelWidget(
                            text: AppStrings.billActiveMonthsLabel,
                          ),
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton(
                                onPressed: controller.selectAllMonths,
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: UiText.tiny(
                                  text: 'کل سال',
                                  color: ContentColor.primary,
                                ),
                              ),
                              TextButton(
                                onPressed: controller.selectSchoolYearMonths,
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: UiText.tiny(
                                  text: '۹ ماه تحصیلی',
                                  color: ContentColor.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Obx(() {
                        final selectedMonths = controller.activeMonths;
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List.generate(12, (idx) {
                            final m = idx + 1;
                            final isSelected = selectedMonths.contains(m);
                            return FilterChip(
                              label: UiText.tiny(
                                text: RecurringBillUi.jalaliMonthNames[idx],
                                color: isSelected
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              selected: isSelected,
                              selectedColor: BgColor.primary,
                              backgroundColor: BgColor.third,
                              checkmarkColor: ContentColor.onPrimary,
                              onSelected: (_) => controller.toggleActiveMonth(m),
                            );
                          }),
                        );
                      }),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),
                _SectionCardWidget(
                  title: 'روش پرداخت، حساب و یادآور',
                  icon: Icons.notifications_active_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FieldLabelWidget(
                        text: AppStrings.planPaymentMethodLabel,
                      ),
                      Obx(() {
                        final kind = controller.billKind.value;
                        final activeMethod = controller.paymentMethod.value;
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: kind.availablePaymentMethods.map((m) {
                            final selected = m == activeMethod;
                            return ChoiceChip(
                              label: UiText.caption(
                                text: m.label,
                                color: selected
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              selected: selected,
                              selectedColor: BgColor.primary,
                              backgroundColor: BgColor.third,
                              onSelected: (_) => controller.setPaymentMethod(m),
                            );
                          }).toList(),
                        );
                      }),
                      Obx(() {
                        if (!controller.paymentMethod.value.showsDefaultAccount) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const UiSpace.vertical(space: Space.s12),
                            const FieldLabelWidget(
                              text: AppStrings.billDefaultAccountLabel,
                              optionalText: AppStrings.optional,
                            ),
                            UiDropdown<int?>(
                              initialValue: controller.selectedAccountId.value,
                              items: [
                                const DropdownMenuEntry<int?>(
                                  value: null,
                                  label: AppStrings.noLinkedAccount,
                                ),
                                ...controller.activeAccounts.map(
                                  (acc) => DropdownMenuEntry<int?>(
                                    value: acc.id,
                                    label:
                                        '${acc.name} (${CurrencyFormatter.format(acc.currentBalance)})',
                                  ),
                                ),
                              ],
                              onSelected: (val) =>
                                  controller.selectedAccountId.value = val,
                            ),
                          ],
                        );
                      }),
                      Obx(() {
                        final kind = controller.billKind.value;
                        if (!kind.supportsPerson) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const UiSpace.vertical(space: Space.s12),
                            FieldLabelWidget(
                              text: kind.personLabel,
                              optionalText: AppStrings.optional,
                            ),
                            UiDropdown<int?>(
                              initialValue: controller.selectedPersonId.value,
                              items: [
                                const DropdownMenuEntry<int?>(
                                  value: null,
                                  label: AppStrings.noLinkedPerson,
                                ),
                                ...controller.persons.map(
                                  (p) => DropdownMenuEntry<int?>(
                                    value: p.id,
                                    label: p.name,
                                  ),
                                ),
                              ],
                              onSelected: (val) =>
                                  controller.selectedPersonId.value = val,
                            ),
                          ],
                        );
                      }),
                      const UiSpace.vertical(space: Space.s12),
                      const FieldLabelWidget(text: AppStrings.reminderDaysLabel),
                      Obx(() {
                        final days = controller.selectedReminderDays;
                        const options = [7, 3, 2, 1, 0];
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: options.map((d) {
                            final selected = days.contains(d);
                            final label = d == 0
                                ? 'روز سررسید'
                                : '${JalaliDateUtils.toPersianDigits('$d')} روز قبل';
                            return FilterChip(
                              label: UiText.caption(
                                text: label,
                                color: selected
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              selected: selected,
                              selectedColor: BgColor.primary,
                              backgroundColor: BgColor.third,
                              checkmarkColor: ContentColor.onPrimary,
                              onSelected: (_) => controller.toggleReminderDay(d),
                            );
                          }).toList(),
                        );
                      }),
                      const UiSpace.vertical(space: Space.s8),
                      Obx(
                        () => SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: controller.isActive.value,
                          title: UiText.t5(
                            text: AppStrings.billIsActiveLabel,
                            color: ContentColor.first,
                          ),
                          onChanged: (v) => controller.isActive.value = v,
                        ),
                      ),
                      const UiSpace.vertical(space: Space.s8),
                      const FieldLabelWidget(
                        text: AppStrings.noteLabel,
                        optionalText: AppStrings.optional,
                      ),
                      UiTextField(
                        controller: controller.noteController,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s16),
                Obx(
                  () => UiFilledButton(
                    expanded: true,
                    state: controller.isSubmitting.value
                        ? UiButtonState.loading
                        : UiButtonState.none,
                    onPressed:
                        controller.isSubmitting.value ? null : _onSubmit,
                    child: UiText.t4(
                      text: AppStrings.save,
                      color: ContentColor.onPrimary,
                    ),
                  ),
                ),
                const UiSpace.vertical(space: Space.s24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionCardWidget extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCardWidget({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: IconColor.primary),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiText.t4(
                  text: title,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s12),
          child,
        ],
      ),
    );
  }
}
