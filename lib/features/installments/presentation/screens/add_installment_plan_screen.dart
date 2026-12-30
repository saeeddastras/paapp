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
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/domain/entities/plan_guarantee_entity.dart';
import 'package:paapp/features/installments/presentation/controllers/add_installment_plan_controller.dart';
import 'package:paapp/features/installments/presentation/utils/installment_category_ui.dart';
import 'package:paapp/features/installments/presentation/widgets/serial_cheques_sheet_widget.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/common.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_bottom_sheet.dart';
import 'package:ui_kit/widgets/ui_button_state.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_dropdown.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class AddInstallmentPlanScreen extends GetView<AddInstallmentPlanController> {
  const AddInstallmentPlanScreen({super.key});

  Future<void> _onSubmit() async {
    final result = await controller.submit();
    if (result == null) return;
    switch (result) {
      case Success():
        Get.back(result: true);
        UiSnackBar.showSuccess(
          controller.isEditMode
              ? AppStrings.updatePlanSuccess
              : AppStrings.createPlanSuccess,
          delay: 180,
        );
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openSerialCheques(BuildContext context) async {
    controller.recalculatePreview();
    final rows = controller.previewRows;
    if (rows.isEmpty) {
      UiSnackBar.showInfo(
        'ابتدا مبلغ قسط و تعداد اقساط را وارد کنید',
        delay: 80,
      );
      return;
    }
    final items = rows
        .map(
          (r) => SerialChequeEntryItem(
            keyId: r.installmentNumber,
            installmentNumber: r.installmentNumber,
            amount: r.amount,
            dueDateEpoch: r.dueDateEpoch,
            isSettled: r.isInitiallyPaid,
            initialSayadiId:
                controller.serialSayadiByNumber[r.installmentNumber] ??
                r.chequeSayadiId,
          ),
        )
        .toList();

    final map = await showSerialChequesSheet(context: context, items: items);
    if (map != null) {
      controller.setSerialSayadiMap(map);
    }
  }

  Future<void> _openAddGuaranteeSheet(BuildContext context) async {
    final result = await UiBottomSheet(
      context,
      title: AppStrings.addGuaranteeLabel,
      description: 'ضامن، سفته یا چک ضمانت مربوط به این طرح را اضافه کنید.',
      showClose: true,
      content: const _AddGuaranteeSheetContent(),
    ).show<PlanGuaranteeEntity>();
    if (result != null) {
      controller.addGuarantee(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: controller.isEditMode
              ? AppStrings.editInstallmentPlanTitle
              : AppStrings.addInstallmentPlanTitle,
        ),
        body: UiContentArea(
          hasScroll: true,
          child: Form(
            key: controller.formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                // ── Section 1: Category & SubType ──
                _FormSectionCardWidget(
                  title: AppStrings.planCategoryLabel,
                  icon: Icons.category_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(() {
                        final active = controller.category.value;
                        return Column(
                          children: InstallmentCategory.values.map((cat) {
                            final selected = cat == active;
                            final bg = selected
                                ? InstallmentCategoryUi.bgColor(cat)
                                : BgColor.third;
                            final border = selected
                                ? InstallmentCategoryUi.iconColor(cat)
                                : BorderColor.first;
                            final iconColor = selected
                                ? InstallmentCategoryUi.iconColor(cat)
                                : IconColor.second;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(
                                bottom: 8,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => controller.setCategory(cat),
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
                                        InstallmentCategoryUi.iconFor(
                                          category: cat,
                                        ),
                                        size: 22,
                                        color: iconColor,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            UiText.t5(
                                              text: cat.label,
                                              color: ContentColor.first,
                                              maxLines: 1,
                                              textOverflow:
                                                  TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            UiText.tiny(
                                              text: cat.shortDescription,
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
                      const SizedBox(height: 4),
                      const FieldLabelWidget(text: AppStrings.planSubTypeLabel),
                      Obx(() {
                        final cat = controller.category.value;
                        final activeSub = controller.subType.value;
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: cat.availableSubTypes.map((sub) {
                            final isSelected = sub == activeSub;
                            return ChoiceChip(
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              label: UiText.caption(
                                text: sub.label,
                                color: isSelected
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              selected: isSelected,
                              selectedColor: BgColor.primary,
                              backgroundColor: BgColor.third,
                              side: BorderSide(
                                color: isSelected
                                    ? BorderColor.primary
                                    : BorderColor.first,
                              ),
                              onSelected: (_) => controller.setSubType(sub),
                            );
                          }).toList(),
                        );
                      }),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),

                // ── Section 2: Title, Provider & Person ──
                _FormSectionCardWidget(
                  title: 'مشخصات اصلی',
                  icon: Icons.description_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(
                        () => FieldLabelWidget(
                          text: controller.category.value.titleLabel,
                          requiredField: true,
                        ),
                      ),
                      Obx(
                        () => UiTextField(
                          controller: controller.titleController,
                          hint: controller.category.value.titleHint,
                          validator: Validators.requiredText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Obx(
                        () => FieldLabelWidget(
                          text: controller.category.value.providerLabel,
                          requiredField: true,
                        ),
                      ),
                      Obx(
                        () => UiTextField(
                          controller: controller.providerController,
                          hint: controller.category.value.providerHint,
                          validator: Validators.requiredText,
                        ),
                      ),
                      Obx(() {
                        final cat = controller.category.value;
                        final sub = controller.subType.value;
                        final suggestions = cat == InstallmentCategory.bankLoan
                            ? AddInstallmentPlanController.commonIranianBanks
                            : sub == InstallmentSubType.bnplPlatform
                                ? AddInstallmentPlanController
                                    .commonBnplPlatforms
                                : const <String>[];
                        if (suggestions.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 8),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: suggestions
                                .map(
                                  (name) => ActionChip(
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    label: UiText.caption(
                                      text: name,
                                      color: ContentColor.first,
                                    ),
                                    backgroundColor: BgColor.third,
                                    side: BorderSide(color: BorderColor.first),
                                    onPressed: () =>
                                        controller.selectQuickProvider(name),
                                  ),
                                )
                                .toList(),
                          ),
                        );
                      }),
                      Obx(() {
                        if (!controller.subType.value.supportsPerson ||
                            controller.persons.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final personId = controller.selectedPersonId.value;
                        final validPersonId =
                            controller.persons.any((p) => p.id == personId)
                                ? personId
                                : null;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const FieldLabelWidget(
                                text: AppStrings.planPersonLabel,
                                optionalText: AppStrings.optional,
                              ),
                              UiDropdown<int?>(
                                key: ValueKey(
                                  'plan_person_${validPersonId}_${controller.persons.length}',
                                ),
                                initialValue: validPersonId,
                                textStyle: TextStyle(
                                  color: ContentColor.first,
                                  fontSize: 13,
                                ),
                                items: [
                                  const DropdownMenuEntry<int?>(
                                    value: null,
                                    label: AppStrings.noLinkedPerson,
                                  ),
                                  ...controller.persons
                                      .where((p) => p.id != null)
                                      .map(
                                        (p) => DropdownMenuEntry<int?>(
                                          value: p.id,
                                          label: p.name,
                                        ),
                                      ),
                                ],
                                onSelected: controller.setPerson,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),

                // ── Section 3: Payment Method & Default Account ──
                _FormSectionCardWidget(
                  title: AppStrings.planPaymentMethodLabel,
                  icon: Icons.payments_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(() {
                        final methods =
                            controller.category.value.availablePaymentMethods;
                        final activeMethod = controller.paymentMethod.value;
                        return Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: methods.map((m) {
                            final isSelected = m == activeMethod;
                            return ChoiceChip(
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              avatar: Icon(
                                InstallmentCategoryUi.paymentMethodIcon(m),
                                size: 16,
                                color: isSelected
                                    ? ContentColor.onPrimary
                                    : IconColor.second,
                              ),
                              label: UiText.caption(
                                text: m.label,
                                color: isSelected
                                    ? ContentColor.onPrimary
                                    : ContentColor.first,
                              ),
                              selected: isSelected,
                              selectedColor: BgColor.primary,
                              backgroundColor: BgColor.third,
                              side: BorderSide(
                                color: isSelected
                                    ? BorderColor.primary
                                    : BorderColor.first,
                              ),
                              onSelected: (_) => controller.setPaymentMethod(m),
                            );
                          }).toList(),
                        );
                      }),
                      Obx(() {
                        final method = controller.paymentMethod.value;
                        if (method.isSalaryDeduction) {
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(top: 10),
                            child: Container(
                              padding: const EdgeInsetsDirectional.all(10),
                              decoration: BoxDecoration(
                                color: BgColor.infoLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: UiText.caption(
                                text:
                                    'اقساط «کسر از حقوق» مستقیم از فیش حقوقی کم می‌شوند و از موجودی آزاد حساب بانکی شما کسر نمی‌گردند.',
                                color: ContentColor.info,
                              ),
                            ),
                          );
                        }
                        if (!method.showsDefaultAccount ||
                            controller.activeAccounts.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        final accountId = controller.selectedAccountId.value;
                        final validAccountId = controller.activeAccounts
                                .any((a) => a.id == accountId)
                            ? accountId
                            : null;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const FieldLabelWidget(
                                text: AppStrings.planDefaultAccountLabel,
                                optionalText: AppStrings.optional,
                              ),
                              UiDropdown<int?>(
                                key: ValueKey(
                                  'plan_account_${validAccountId}_${controller.activeAccounts.length}',
                                ),
                                initialValue: validAccountId,
                                textStyle: TextStyle(
                                  color: ContentColor.first,
                                  fontSize: 13,
                                ),
                                items: [
                                  const DropdownMenuEntry<int?>(
                                    value: null,
                                    label: AppStrings.noLinkedAccount,
                                  ),
                                  ...controller.activeAccounts
                                      .where((a) => a.id != null)
                                      .map(
                                        (a) => DropdownMenuEntry<int?>(
                                          value: a.id,
                                          label: a.name,
                                        ),
                                      ),
                                ],
                                onSelected: controller.setDefaultAccount,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),

                // ── Section 4: Financial Details & Schedule ──
                _FormSectionCardWidget(
                  title: 'مبالغ و زمان‌بندی اقساط',
                  icon: Icons.calculate_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Obx(
                        () => AmountTextFieldWidget(
                          controller: controller.principalAmountController,
                          label: controller.category.value.principalLabel,
                          onChanged: controller.onPrincipalOrFeeChanged,
                        ),
                      ),
                      if (!controller.isEditMode)
                        Obx(() {
                          final principal =
                              controller.parsedPrincipalAmount.value;
                          final canShowDeposit =
                              !controller.category.value.isStoreBnpl &&
                                  principal != null &&
                                  principal > 0 &&
                                  controller.activeAccounts.isNotEmpty;
                          if (!canShowDeposit) {
                            return const SizedBox.shrink();
                          }
                          final enabled =
                              controller.depositLoanPrincipalToAccount.value;
                          final depositAccId =
                              controller.depositLoanAccountId.value;
                          final validDepositAccId = controller.activeAccounts
                                  .any((a) => a.id == depositAccId)
                              ? depositAccId
                              : null;
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(top: 10),
                            child: Container(
                              padding: const EdgeInsetsDirectional.all(10),
                              decoration: BoxDecoration(
                                color: enabled
                                    ? BgColor.successLight
                                    : BgColor.third,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            UiText.caption(
                                              text: AppStrings
                                                  .depositLoanPrincipalLabel,
                                              color: ContentColor.first,
                                            ),
                                            const SizedBox(height: 2),
                                            UiText.tiny(
                                              text:
                                                  'به‌عنوان تسهیلات دریافتی به موجودی حساب اضافه می‌شود (بدون محاسبه در درآمد).',
                                              color: ContentColor.second,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: enabled,
                                        onChanged: controller
                                            .toggleDepositLoanPrincipal,
                                      ),
                                    ],
                                  ),
                                  if (enabled) ...[
                                    const SizedBox(height: 8),
                                    const FieldLabelWidget(
                                      text: AppStrings.depositLoanAccountLabel,
                                      requiredField: true,
                                    ),
                                    UiDropdown<int?>(
                                      key: ValueKey(
                                        'deposit_acc_${validDepositAccId}_${controller.activeAccounts.length}',
                                      ),
                                      initialValue: validDepositAccId,
                                      textStyle: TextStyle(
                                        color: ContentColor.first,
                                        fontSize: 13,
                                      ),
                                      items: controller.activeAccounts
                                          .where((a) => a.id != null)
                                          .map(
                                            (a) => DropdownMenuEntry<int?>(
                                              value: a.id,
                                              label:
                                                  '${a.name} (${CurrencyFormatter.format(a.currentBalance)})',
                                            ),
                                          )
                                          .toList(),
                                      onSelected:
                                          controller.setDepositLoanAccount,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }),
                      Obx(() {
                        if (!controller.subType.value.supportsDownPayment) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: AmountTextFieldWidget(
                            controller: controller.downPaymentController,
                            label:
                                '${AppStrings.downPaymentLabel} ${AppStrings.optional}',
                            onChanged: controller.onPrincipalOrFeeChanged,
                          ),
                        );
                      }),
                      Obx(() {
                        if (!controller.subType.value.supportsUpfrontFee) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: AmountTextFieldWidget(
                            controller: controller.upfrontFeeController,
                            label:
                                '${AppStrings.upfrontFeeLabel} ${AppStrings.optional}',
                            onChanged: controller.onPrincipalOrFeeChanged,
                          ),
                        );
                      }),
                      Obx(() {
                        if (!controller.subType.value.supportsInterestRate) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabelWidget(
                                text: AppStrings.interestRateLabel,
                                optionalText: AppStrings.optional,
                              ),
                              UiTextField(
                                controller: controller.interestRateController,
                                hint: 'مثلاً: ۴ یا ۲۳',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                onChanged: controller.onInterestRateChanged,
                              ),
                            ],
                          ),
                        );
                      }),
                      if (!controller.isEditMode) ...[
                        const SizedBox(height: 12),
                        AmountTextFieldWidget(
                          controller: controller.installmentAmountController,
                          label: AppStrings.installmentAmountLabel,
                          requiredField: true,
                          onChanged: controller.onInstallmentAmountChanged,
                          validator: Validators.positiveAmount,
                        ),
                        const SizedBox(height: 12),
                        const FieldLabelWidget(
                          text: AppStrings.totalCountLabel,
                          requiredField: true,
                        ),
                        UiTextField(
                          controller: controller.countController,
                          keyboardType: TextInputType.number,
                          onChanged: controller.onCountChanged,
                          validator: (val) {
                            final raw =
                                CurrencyFormatter.toEnglishDigits(val ?? '');
                            final parsed = int.tryParse(raw.trim());
                            if (parsed == null || parsed <= 0 || parsed > 360) {
                              return '۱ تا ۳۶۰';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        const FieldLabelWidget(
                          text: AppStrings.initialPaidCountLabel,
                          optionalText: AppStrings.optional,
                        ),
                        UiTextField(
                          controller: controller.paidCountController,
                          hint: AppStrings.initialPaidCountHint,
                          keyboardType: TextInputType.number,
                          onChanged: controller.onPaidCountChanged,
                          validator: (val) {
                            final raw = CurrencyFormatter.toEnglishDigits(
                              val ?? '',
                            ).trim();
                            if (raw.isEmpty) return null;
                            final parsed = int.tryParse(raw);
                            final total = controller.totalCountValue.value;
                            if (parsed == null || parsed < 0) {
                              return 'عدد نامعتبر است';
                            }
                            if (total > 0 && parsed > total) {
                              return 'نباید از تعداد کل اقساط بیشتر باشد';
                            }
                            return null;
                          },
                        ),
                        Obx(() {
                          final total = controller.totalCountValue.value;
                          final paid = controller.paidCountValue.value;
                          if (total <= 0 || paid < 0 || paid > total) {
                            return const SizedBox.shrink();
                          }
                          final remaining = total - paid;
                          final statusText = paid == 0
                              ? 'تمام ${JalaliDateUtils.toPersianDigits(total.toString())} قسط در انتظار سررسید'
                              : '${JalaliDateUtils.toPersianDigits(paid.toString())} قسط پرداخت‌شده • ${JalaliDateUtils.toPersianDigits(remaining.toString())} قسط باقی‌مانده';
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(top: 6),
                            child: UiText.caption(
                              text: statusText,
                              color: paid > 0
                                  ? ContentColor.primary
                                  : ContentColor.second,
                            ),
                          );
                        }),
                        const SizedBox(height: 12),
                        AmountTextFieldWidget(
                          controller: controller.totalAmountController,
                          label: AppStrings.totalAmountLabel,
                          requiredField: true,
                          onChanged: controller.onTotalAmountChanged,
                          validator: Validators.positiveAmount,
                        ),
                      ] else ...[
                        const SizedBox(height: 12),
                        _EditModeScheduleSummaryWidget(controller: controller),
                      ],
                      // Live real financing cost summary
                      Obx(() {
                        final cost = controller.liveRealCost.value;
                        final pct = controller.liveRealCostPercent.value;
                        if (cost == null || pct == null) {
                          return const SizedBox.shrink();
                        }
                        final pctText = JalaliDateUtils.toPersianDigits(
                          pct.toStringAsFixed(1),
                        );
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 10),
                          child: Container(
                            padding: const EdgeInsetsDirectional.all(10),
                            decoration: BoxDecoration(
                              color: cost > 0
                                  ? BgColor.warningLight
                                  : BgColor.successLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.analytics_outlined,
                                  size: 16,
                                  color: cost > 0
                                      ? IconColor.warning
                                      : IconColor.success,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: UiText.caption(
                                    text: cost > 0
                                        ? 'ما‌به‌التفاوت (بهای تامین مالی): ${CurrencyFormatter.format(cost)} ($pctText٪)'
                                        : 'بدون سود و کارمزد اضافه',
                                    color: cost > 0
                                        ? ContentColor.warning
                                        : ContentColor.success,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      if (!controller.isEditMode) ...[
                        const SizedBox(height: 12),
                        const FieldLabelWidget(
                          text: AppStrings.intervalTypeLabel,
                          requiredField: true,
                        ),
                        Obx(
                          () => UiDropdown<InstallmentIntervalType>(
                            key: ValueKey(
                              'interval_${controller.intervalType.value.code}',
                            ),
                            initialValue: controller.intervalType.value,
                            textStyle: TextStyle(
                              color: ContentColor.first,
                              fontSize: 13,
                            ),
                            items: InstallmentIntervalType.values
                                .map(
                                  (type) =>
                                      DropdownMenuEntry<InstallmentIntervalType>(
                                    value: type,
                                    label: type.label,
                                  ),
                                )
                                .toList(),
                            onSelected: (val) {
                              if (val != null) controller.setIntervalType(val);
                            },
                          ),
                        ),
                        Obx(() {
                          if (controller.intervalType.value !=
                              InstallmentIntervalType.custom) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(top: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const FieldLabelWidget(
                                  text: AppStrings.customIntervalDaysLabel,
                                  requiredField: true,
                                ),
                                UiTextField(
                                  controller: controller.customDaysController,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) =>
                                      controller.recalculatePreview(),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 12),
                        Obx(() {
                          final paid = controller.paidCountValue.value;
                          final total = controller.totalCountValue.value;
                          final hasSplit = paid > 0 && paid < total;
                          final isNextUnpaid =
                              controller.anchorDateIsFirstUnpaid.value;
                          final label = hasSplit && isNextUnpaid
                              ? 'تاریخ سررسید قسط بعدی (قسط ${JalaliDateUtils.toPersianDigits((paid + 1).toString())})'
                              : AppStrings.firstDueDateLabel;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasSplit) ...[
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    ChoiceChip(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      label: UiText.caption(
                                        text:
                                            'سررسید قسط بعدی (قسط ${JalaliDateUtils.toPersianDigits((paid + 1).toString())})',
                                        color: isNextUnpaid
                                            ? ContentColor.onPrimary
                                            : ContentColor.first,
                                      ),
                                      selected: isNextUnpaid,
                                      selectedColor: BgColor.primary,
                                      backgroundColor: BgColor.third,
                                      onSelected: (_) =>
                                          controller.setAnchorDateMode(true),
                                    ),
                                    ChoiceChip(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      label: UiText.caption(
                                        text: 'سررسید قسط اول وام',
                                        color: !isNextUnpaid
                                            ? ContentColor.onPrimary
                                            : ContentColor.first,
                                      ),
                                      selected: !isNextUnpaid,
                                      selectedColor: BgColor.primary,
                                      backgroundColor: BgColor.third,
                                      onSelected: (_) =>
                                          controller.setAnchorDateMode(false),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              FieldLabelWidget(
                                text: label,
                                requiredField: true,
                              ),
                            ],
                          );
                        }),
                        Obx(
                          () => JalaliDatePickerFieldWidget(
                            selectedDate: controller.firstDueJalali.value,
                            onChanged: controller.setFirstDueJalali,
                          ),
                        ),
                      ],
                      // Serial Cheques button when paymentMethod == CHEQUE
                      if (!controller.isEditMode)
                        Obx(() {
                          if (!controller.paymentMethod.value.isCheque) {
                            return const SizedBox.shrink();
                          }
                        final total = controller.previewRows.length;
                        final registered = controller.registeredSayadiCount;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Container(
                            padding: const EdgeInsetsDirectional.all(10),
                            decoration: BoxDecoration(
                              color: BgColor.primaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.confirmation_number_outlined,
                                      size: 18,
                                      color: IconColor.primary,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: UiText.caption(
                                        text: total > 0
                                            ? 'ثبت سریالی چک‌ها (${JalaliDateUtils.toPersianDigits('$registered')} از ${JalaliDateUtils.toPersianDigits('$total')})'
                                            : 'ورود سریالی چک‌های صیادی',
                                        color: ContentColor.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                UiOutlinedButton.icon(
                                  size: UiSize.small,
                                  expanded: true,
                                  onPressed: () => _openSerialCheques(context),
                                  icon: const Icon(
                                    Icons.playlist_add_rounded,
                                    size: 18,
                                  ),
                                  label: UiText.caption(
                                    text: AppStrings.serialChequesButton,
                                    color: ContentColor.primary,
                                    maxLines: 1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: UiText.caption(
                                        text: AppStrings.autoCreateChequesLabel,
                                        color: ContentColor.first,
                                      ),
                                    ),
                                    Switch(
                                      value: controller.autoCreateCheques.value,
                                      onChanged:
                                          controller.toggleAutoCreateCheques,
                                    ),
                                  ],
                                ),
                                if (controller.autoCreateCheques.value) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: UiText.tiny(
                                          text: AppStrings
                                              .chequeSayadRegisteredLabel,
                                          color: ContentColor.second,
                                        ),
                                      ),
                                      Switch(
                                        value:
                                            controller.isSayadRegistered.value,
                                        onChanged:
                                            controller.toggleSayadRegistered,
                                      ),
                                    ],
                                  ),
                                  if (controller.selectedAccountId.value ==
                                          null &&
                                      controller.activeAccounts.isNotEmpty)
                                    Padding(
                                      padding:
                                          const EdgeInsetsDirectional.only(
                                        top: 4,
                                      ),
                                      child: UiText.tiny(
                                        text:
                                            'برای دریافت هشدار کسری موجودی چک‌ها، حساب جاری را در بخش «روش پرداخت» انتخاب کنید.',
                                        color: ContentColor.warning,
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        );
                        }),
                    ],
                  ),
                ),
                const UiSpace.vertical(space: Space.s12),

                // ── Section 5: Type-Aware Additional Details ──
                _FormSectionCardWidget(
                  title: 'اطلاعات تکمیلی و یادآور',
                  icon: Icons.tune_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Optional disbursement / purchase date
                      Obx(() {
                        final enabled = controller.hasDisbursementDate.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: UiText.caption(
                                    text: AppStrings.disbursementDateLabel,
                                    color: ContentColor.first,
                                  ),
                                ),
                                Switch(
                                  value: enabled,
                                  onChanged: controller.toggleDisbursementDate,
                                ),
                              ],
                            ),
                            if (enabled) ...[
                              const SizedBox(height: 6),
                              JalaliDatePickerFieldWidget(
                                selectedDate:
                                    controller.disbursementJalali.value ??
                                        JalaliDateUtils.todayJalali(),
                                onChanged: controller.setDisbursementJalali,
                              ),
                            ],
                          ],
                        );
                      }),

                      // Reference Code (hidden for storeBnpl & homeFund & personalLoan)
                      Obx(() {
                        final sub = controller.subType.value;
                        if (!sub.supportsReferenceCode) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FieldLabelWidget(
                                text: sub.referenceCodeLabel,
                                optionalText: AppStrings.optional,
                              ),
                              UiTextField(
                                controller: controller.referenceCodeController,
                              ),
                            ],
                          ),
                        );
                      }),

                      // Multi-Guarantees (hidden for storeBnpl & homeFund & gov & legal)
                      Obx(() {
                        if (!controller.subType.value.supportsGuarantee) {
                          return const SizedBox.shrink();
                        }
                        final items = controller.guarantees;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: FieldLabelWidget(
                                      text: AppStrings.guaranteesTitle,
                                      optionalText: AppStrings.optional,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _openAddGuaranteeSheet(context),
                                    icon: Icon(
                                      Icons.add_circle_outline_rounded,
                                      size: 18,
                                      color: IconColor.primary,
                                    ),
                                    label: UiText.caption(
                                      text: 'افزودن',
                                      color: ContentColor.primary,
                                    ),
                                  ),
                                ],
                              ),
                              if (items.isNotEmpty)
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (var i = 0; i < items.length; i++)
                                      InputChip(
                                        backgroundColor: BgColor.third,
                                        label: UiText.caption(
                                          text: _guaranteeChipLabel(items[i]),
                                          color: ContentColor.first,
                                        ),
                                        onDeleted: () =>
                                            controller.removeGuaranteeAt(i),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        );
                      }),

                      // Penalty Rate (hidden for storeBnpl & homeFund & etc.)
                      Obx(() {
                        if (!controller.subType.value.supportsPenalty) {
                          return const SizedBox.shrink();
                        }
                        final interest = controller.parsedInterestRate.value;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabelWidget(
                                text: AppStrings.penaltyRateLabel,
                                optionalText: AppStrings.optional,
                              ),
                              UiTextField(
                                controller: controller.penaltyRateController,
                                hint: 'مثلاً: ۶',
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                              ),
                              if (interest != null && interest > 0) ...[
                                const SizedBox(height: 6),
                                ActionChip(
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  label: UiText.tiny(
                                    text:
                                        'پیشنهاد عرف بانکی: نرخ سود + ۶٪ (${JalaliDateUtils.toPersianDigits((interest + 6).toStringAsFixed(0))}٪)',
                                    color: ContentColor.primary,
                                  ),
                                  backgroundColor: BgColor.primaryLight,
                                  onPressed:
                                      controller.applySuggestedPenaltyRate,
                                ),
                              ],
                            ],
                          ),
                        );
                      }),

                      const SizedBox(height: 12),
                      UiText.t5(
                        text: AppStrings.reminderDaysLabel,
                        color: ContentColor.first,
                      ),
                      const SizedBox(height: 6),
                      Obx(
                        () => Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: AddInstallmentPlanController
                              .availableReminderOffsets
                              .map((offset) {
                            final selected = controller.selectedReminderDays
                                .contains(offset);
                            final label = offset == 0
                                ? 'روز سررسید'
                                : '${JalaliDateUtils.toPersianDigits(offset.toString())} روز قبل';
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
                              onSelected: (_) =>
                                  controller.toggleReminderOffset(offset),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 12),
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

                if (!controller.isEditMode) ...[
                  const UiSpace.vertical(space: Space.s16),
                  _SchedulePreviewCardWidget(controller: controller),
                ],
                const UiSpace.vertical(space: Space.s16),
                Obx(
                  () => UiFilledButton(
                    expanded: true,
                    state: controller.isSubmitting.value
                        ? UiButtonState.loading
                        : UiButtonState.none,
                    onPressed: _onSubmit,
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
      ),
    );
  }

  static String _guaranteeChipLabel(PlanGuaranteeEntity g) {
    final parts = <String>[g.guaranteeType.label];
    if (g.name != null && g.name!.isNotEmpty) {
      parts.add(g.name!);
    }
    if (g.amount != null && g.amount! > 0) {
      parts.add(CurrencyFormatter.format(g.amount!));
    }
    return parts.join(' • ');
  }
}

class _EditModeScheduleSummaryWidget extends StatelessWidget {
  final AddInstallmentPlanController controller;

  const _EditModeScheduleSummaryWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    final plan = controller.editingPlan;
    final summary = controller.editingSummary;
    if (plan == null) return const SizedBox.shrink();

    final paidFa = JalaliDateUtils.toPersianDigits(
      '${summary?.paidCount ?? 0}',
    );
    final totalFa = JalaliDateUtils.toPersianDigits('${plan.totalCount}');
    final nextOpen = summary?.nextOpenInstallment;
    final openCountFa = JalaliDateUtils.toPersianDigits(
      '${summary?.openInstallmentsCount ?? 0}',
    );
    final dueDateLabel = nextOpen == null
        ? ''
        : (summary?.paidCount ?? 0) == 0
            ? AppStrings.firstDueDateLabel
            : 'تاریخ سررسید قسط بعدی (قسط ${JalaliDateUtils.toPersianDigits('${nextOpen.installmentNumber}')})';

    return Container(
      padding: const EdgeInsetsDirectional.all(10),
      decoration: BoxDecoration(
        color: BgColor.third,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.tiny(
                      text: AppStrings.totalAmountLabel,
                      color: ContentColor.second,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: UiText.caption(
                        text: CurrencyFormatter.format(plan.totalAmount),
                        color: ContentColor.first,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.tiny(
                      text: 'اقساط پرداخت‌شده / کل',
                      color: ContentColor.second,
                      maxLines: 1,
                    ),
                    const SizedBox(height: 2),
                    UiText.caption(
                      text: '$paidFa از $totalFa قسط (${plan.intervalType.label})',
                      color: ContentColor.first,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (nextOpen != null) ...[
            const SizedBox(height: 10),
            FieldLabelWidget(text: dueDateLabel),
            Obx(
              () => JalaliDatePickerFieldWidget(
                selectedDate: controller.firstDueJalali.value,
                onChanged: controller.setFirstDueJalali,
              ),
            ),
            const SizedBox(height: 6),
            Obx(
              () => UiText.tiny(
                text: controller.hasEditDueDateChanged.value
                    ? 'با ذخیره، سررسید $openCountFa قسط پرداخت‌نشده و چک‌های در انتظار متصل مطابق الگوی تکرار جابه‌جا می‌شود.'
                    : 'با تغییر این تاریخ، سررسید اقساط پرداخت‌نشده مطابق الگوی تکرار جابه‌جا می‌شود.',
                color: controller.hasEditDueDateChanged.value
                    ? ContentColor.primary
                    : ContentColor.second,
              ),
            ),
          ],
          const SizedBox(height: 6),
          UiText.tiny(
            text:
                'برای ویرایش مبلغ هر قسط یا شناسه چک‌ها، از جدول اقساط در صفحه جزئیات طرح اقدام کنید.',
            color: ContentColor.second,
          ),
        ],
      ),
    );
  }
}

class _FormSectionCardWidget extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _FormSectionCardWidget({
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
              Icon(icon, size: 18, color: IconColor.primary),
              const SizedBox(width: 6),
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
          const SizedBox(height: 10),
          Container(height: 1, color: BorderColor.first),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _AddGuaranteeSheetContent extends StatefulWidget {
  const _AddGuaranteeSheetContent();

  @override
  State<_AddGuaranteeSheetContent> createState() =>
      _AddGuaranteeSheetContentState();
}

class _AddGuaranteeSheetContentState extends State<_AddGuaranteeSheetContent> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _sayadiController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  GuaranteeType _type = GuaranteeType.guarantor;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    _sayadiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = GuaranteeType.values
        .where((g) => g != GuaranteeType.none)
        .toList(growable: false);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: options.map((g) {
              final selected = g == _type;
              return ChoiceChip(
                label: UiText.caption(
                  text: g.label,
                  color: selected ? ContentColor.onPrimary : ContentColor.first,
                ),
                selected: selected,
                selectedColor: BgColor.primary,
                backgroundColor: BgColor.third,
                onSelected: (_) => setState(() => _type = g),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          FieldLabelWidget(
            text: AppStrings.guarantorNameLabel,
            requiredField: _type == GuaranteeType.guarantor,
            optionalText:
                _type == GuaranteeType.guarantor ? null : AppStrings.optional,
          ),
          UiTextField(
            controller: _nameController,
            validator: _type == GuaranteeType.guarantor
                ? Validators.requiredText
                : null,
          ),
          if (_type == GuaranteeType.guarantor) ...[
            const SizedBox(height: 12),
            const FieldLabelWidget(
              text: AppStrings.guarantorPhoneLabel,
              optionalText: AppStrings.optional,
            ),
            UiTextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
          ],
          if (_type == GuaranteeType.cheque ||
              _type == GuaranteeType.promissoryNote) ...[
            const SizedBox(height: 12),
            AmountTextFieldWidget(
              controller: _amountController,
              label:
                  '${AppStrings.guaranteeAmountLabel} ${AppStrings.optional}',
            ),
          ],
          if (_type == GuaranteeType.cheque) ...[
            const SizedBox(height: 12),
            const FieldLabelWidget(
              text: AppStrings.sayadiIdLabel,
              optionalText: AppStrings.optional,
            ),
            UiTextField(
              controller: _sayadiController,
              keyboardType: TextInputType.number,
              maxLength: 16,
            ),
          ],
          const SizedBox(height: 16),
          UiFilledButton(
            expanded: true,
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              Navigator.of(context, rootNavigator: true).pop(
                PlanGuaranteeEntity(
                  guaranteeType: _type,
                  name: _nameController.text.trim().isEmpty
                      ? null
                      : _nameController.text.trim(),
                  phone: _phoneController.text.trim().isEmpty
                      ? null
                      : _phoneController.text.trim(),
                  amount: CurrencyFormatter.parse(_amountController.text),
                  sayadiId: _sayadiController.text.trim().isEmpty
                      ? null
                      : _sayadiController.text.trim(),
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

class _SchedulePreviewCardWidget extends StatelessWidget {
  final AddInstallmentPlanController controller;

  const _SchedulePreviewCardWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final rows = controller.previewRows;
      if (rows.isEmpty) return const SizedBox.shrink();

      final paidRows = rows.where((r) => r.isInitiallyPaid).toList();
      final unpaidRows = rows.where((r) => !r.isInitiallyPaid).toList();
      final paidSum = paidRows.fold<int>(0, (s, r) => s + r.amount);

      final previewSlice = unpaidRows.take(4).toList();
      final lastUnpaidRow = unpaidRows.isNotEmpty ? unpaidRows.last : null;

      return UiCard.medium(
        color: BgColor.second,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            UiText.t4(
              text: AppStrings.previewScheduleTitle,
              color: ContentColor.first,
            ),
            const UiSpace.vertical(space: Space.s6),
            if (paidRows.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: UiText.caption(
                        text: paidRows.length == 1
                            ? 'قسط ۱ • پرداخت‌شده'
                            : 'اقساط ۱ تا ${JalaliDateUtils.toPersianDigits(paidRows.length.toString())} • پرداخت‌شده',
                        color: ContentColor.success,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Flexible(
                      child: UiText.caption(
                        text: CurrencyFormatter.format(paidSum),
                        color: ContentColor.success,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (unpaidRows.isEmpty)
              UiText.caption(
                text: 'تمام اقساط این طرح به‌عنوان پرداخت‌شده ثبت می‌شوند.',
                color: ContentColor.second,
              )
            else ...[
              ...previewSlice.map(
                (row) => Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      if ((row.chequeSayadiId ?? '').isNotEmpty) ...[
                        Icon(
                          Icons.confirmation_number_outlined,
                          size: 13,
                          color: IconColor.primary,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: UiText.caption(
                          text:
                              'قسط ${JalaliDateUtils.toPersianDigits(row.installmentNumber.toString())} • ${JalaliDateUtils.formatEpoch(row.dueDateEpoch)}',
                          color: ContentColor.second,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const UiSpace.horizontal(space: Space.s8),
                      Flexible(
                        child: UiText.caption(
                          text: CurrencyFormatter.format(row.amount),
                          color: ContentColor.first,
                          maxLines: 1,
                          textOverflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (unpaidRows.length > 4 && lastUnpaidRow != null) ...[
                const UiSpace.vertical(space: Space.s4),
                UiText.caption(
                  text: '...',
                  color: ContentColor.third,
                ),
                Row(
                  children: [
                    if ((lastUnpaidRow.chequeSayadiId ?? '').isNotEmpty) ...[
                      Icon(
                        Icons.confirmation_number_outlined,
                        size: 13,
                        color: IconColor.primary,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: UiText.caption(
                        text:
                            'قسط ${JalaliDateUtils.toPersianDigits(lastUnpaidRow.installmentNumber.toString())} (آخرین) • ${JalaliDateUtils.formatEpoch(lastUnpaidRow.dueDateEpoch)}',
                        color: ContentColor.second,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const UiSpace.horizontal(space: Space.s8),
                    Flexible(
                      child: UiText.caption(
                        text: CurrencyFormatter.format(lastUnpaidRow.amount),
                        color: ContentColor.first,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      );
    });
  }
}
