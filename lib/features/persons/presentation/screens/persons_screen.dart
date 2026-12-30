import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';
import 'package:paapp/features/persons/presentation/widgets/add_edit_person_sheet_widget.dart';
import 'package:paapp/features/persons/presentation/widgets/settle_person_sheet_widget.dart';
import 'package:ui_kit/buttons.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/theme/ui_constant.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
import 'package:ui_kit/widgets/ui_divider.dart';
import 'package:ui_kit/widgets/ui_snack_bar.dart';
import 'package:ui_kit/widgets/ui_space.dart';
import 'package:ui_kit/widgets/ui_text.dart';
import 'package:ui_kit/widgets/ui_text_field.dart';

class PersonsScreen extends GetView<PersonsController> {
  final bool isRootTab;

  const PersonsScreen({super.key, this.isRootTab = false});

  Future<void> _openCreatePerson(BuildContext context) async {
    final payload = await showAddEditPersonSheet(context: context);
    if (payload == null) return;

    final res = await controller.createPerson(
      CreatePersonParams(
        name: payload.name,
        phone: payload.phone,
        cardNumber: payload.cardNumber,
        iban: payload.iban,
        groupTag: payload.groupTag,
        includeInNetWorth: payload.includeInNetWorth,
      ),
    );
    switch (res) {
      case Success(:final data):
        UiSnackBar.showSuccess('شخص با موفقیت ثبت شد');
        await Get.toNamed(AppRoutes.personDetail, arguments: data);
        await controller.loadPersons();
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openEditPerson(
    BuildContext context,
    PersonEntity person,
  ) async {
    if (person.id == null) return;
    final payload = await showAddEditPersonSheet(
      context: context,
      initialPerson: person,
    );
    if (payload == null) return;

    final res = await controller.updatePerson(
      UpdatePersonParams(
        id: person.id!,
        name: payload.name,
        phone: payload.phone,
        cardNumber: payload.cardNumber,
        iban: payload.iban,
        groupTag: payload.groupTag,
        includeInNetWorth: payload.includeInNetWorth,
      ),
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess('مشخصات شخص به‌روزرسانی شد');
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openQuickSettle(
    BuildContext context,
    PersonEntity person,
  ) async {
    if (person.id == null || person.netBalance == 0) return;
    final payload = await showSettlePersonSheet(
      context: context,
      personName: person.name,
      currentNetBalance: person.netBalance,
      activeAccounts: controller.activeAccounts.toList(),
      imageStorageService: controller.imageStorageService,
    );
    if (payload == null) return;

    final res = await controller.settlePerson(
      personId: person.id!,
      type: payload.type,
      amount: payload.amount,
      title: payload.title,
      entryDate: payload.entryDate,
      note: payload.note,
      trackingCode: payload.trackingCode,
      localReceiptSourcePath: payload.localReceiptSourcePath,
      accountId: payload.accountId,
      closePeriodAfterSettle: payload.closePeriodAfterSettle,
    );
    switch (res) {
      case Success():
        UiSnackBar.showSuccess(AppStrings.personSettleSuccess);
      case Err(:final failure):
        UiSnackBar.showFailure(failure.message);
    }
  }

  Future<void> _openPersonDetail(PersonEntity person) async {
    if (person.id == null) return;
    await Get.toNamed(AppRoutes.personDetail, arguments: person.id!);
    await controller.loadPersons();
  }

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Scaffold(
        backgroundColor: BgColor.first,
        appBar: UiAppBar(
          title: AppStrings.personsTitle,
          showLeading: !isRootTab,
        ),
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'persons_add_fab',
          backgroundColor: BgColor.primary,
          foregroundColor: ContentColor.onPrimary,
          onPressed: () => _openCreatePerson(context),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: UiText.t5(
            text: AppStrings.addPersonFab,
            color: ContentColor.onPrimary,
          ),
        ),
        body: UiContentArea(
          hasScroll: true,
          child: RefreshIndicator(
            onRefresh: controller.loadPersons,
            child: Obx(() {
              if (controller.isLoading.value && controller.persons.isEmpty) {
                return Center(child: UiLoading.medium());
              }
              final error = controller.errorMessage.value;
              if (error != null && controller.persons.isEmpty) {
                return Center(
                  child: UiMessageBox.ghost(
                    type: MessageBoxType.error,
                    title: AppStrings.unexpectedError,
                    content: error,
                  ),
                );
              }
              if (controller.persons.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 24, 0, 96),
                  children: [
                    _PersonsEmptyStateCard(
                      onCreatePerson: () => _openCreatePerson(context),
                    ),
                  ],
                );
              }

              final visible = controller.displayedPersons;

              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.only(top: 8, bottom: 96),
                children: [
                  _PersonsSummaryHeaderWidget(controller: controller),
                  const UiSpace.vertical(space: Space.s12),
                  UiTextField(
                    controller: controller.searchController,
                    hint: AppStrings.personsSearchHint,
                    onChanged: (v) => controller.setSearchQuery(v ?? ''),
                    suffixIcon: controller.searchQuery.value.isNotEmpty
                        ? IconButton(
                            onPressed: controller.clearSearch,
                            icon: Icon(
                              Icons.close_rounded,
                              color: IconColor.second,
                            ),
                          )
                        : Icon(Icons.search_rounded, color: IconColor.second),
                  ),
                  const UiSpace.vertical(space: Space.s10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: PersonsListFilter.values.length,
                      separatorBuilder: (_, _) =>
                          const UiSpace.horizontal(space: Space.s6),
                      itemBuilder: (_, index) {
                        final filter = PersonsListFilter.values[index];
                        final isSelected =
                            controller.selectedFilter.value == filter;
                        final count = controller.countForFilter(filter);
                        return ChoiceChip(
                          showCheckmark: false,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          label: UiText.caption(
                            text:
                                '${filter.label} (${JalaliDateUtils.toPersianDigits('$count')})',
                            color: isSelected
                                ? ContentColor.onPrimary
                                : ContentColor.first,
                          ),
                          selected: isSelected,
                          selectedColor: BgColor.primary,
                          backgroundColor: BgColor.second,
                          side: BorderSide(
                            color: isSelected
                                ? BorderColor.primary
                                : BorderColor.divider,
                          ),
                          onSelected: (_) => controller.setFilter(filter),
                        );
                      },
                    ),
                  ),
                  const UiSpace.vertical(space: Space.s8),
                  SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: PersonGroupTag.values.length,
                      separatorBuilder: (_, _) =>
                          const UiSpace.horizontal(space: Space.s6),
                      itemBuilder: (_, index) {
                        final tag = PersonGroupTag.values[index];
                        final isSelected =
                            controller.selectedGroupFilter.value == tag;
                        return FilterChip(
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          showCheckmark: false,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          label: UiText.tiny(
                            text: tag.label,
                            color: isSelected
                                ? ContentColor.primary
                                : ContentColor.second,
                          ),
                          selected: isSelected,
                          selectedColor: BgColor.primaryLight,
                          backgroundColor: BgColor.second,
                          side: BorderSide(
                            color: isSelected
                                ? BorderColor.primary
                                : BorderColor.divider,
                          ),
                          onSelected: (_) => controller.setGroupFilter(tag),
                        );
                      },
                    ),
                  ),
                  const UiSpace.vertical(space: Space.s12),
                  if (visible.isEmpty)
                    UiCard.medium(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 36,
                              color: IconColor.third,
                            ),
                            const UiSpace.vertical(space: Space.s8),
                            UiText.subtitle(
                              text: AppStrings.noFilteredResults,
                              color: ContentColor.second,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final person in visible) ...[
                      _PersonCardWidget(
                        person: person,
                        formattedBalance: controller.formatAmount(
                          person.netBalance.abs(),
                        ),
                        canSettle: controller.canSettleDirectly &&
                            person.netBalance != 0,
                        onTap: () => _openPersonDetail(person),
                        onSettle: () => _openQuickSettle(context, person),
                        onEdit: () => _openEditPerson(context, person),
                      ),
                      const UiSpace.vertical(space: Space.s10),
                    ],
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _PersonsEmptyStateCard extends StatelessWidget {
  final VoidCallback onCreatePerson;

  const _PersonsEmptyStateCard({required this.onCreatePerson});

  @override
  Widget build(BuildContext context) {
    return UiCard.medium(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: BgColor.primaryLight,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.people_outline_rounded,
                size: 32,
                color: IconColor.primary,
              ),
            ),
            const UiSpace.vertical(space: Space.s12),
            UiText.t3(
              text: AppStrings.noPersonsEmpty,
              color: ContentColor.first,
              textAlign: TextAlign.center,
            ),
            const UiSpace.vertical(space: Space.s6),
            UiText.caption(
              text:
                  'بدهی‌ها و بستانکاری‌های خود را با اشخاص ثبت کنید و هر زمان خواستید کلی یا موردی تسویه نمایید.',
              color: ContentColor.second,
              textAlign: TextAlign.center,
              maxLines: 3,
            ),
            const UiSpace.vertical(space: Space.s16),
            UiFilledButton.icon(
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: UiText.t5(
                text: AppStrings.addPersonTitle,
                color: ContentColor.onPrimary,
              ),
              onPressed: onCreatePerson,
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonsSummaryHeaderWidget extends StatelessWidget {
  final PersonsController controller;

  const _PersonsSummaryHeaderWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    final net = controller.netLedgerBalance;
    final isPositive = net > 0;
    final isNegative = net < 0;
    final netColor = isPositive
        ? ContentColor.success
        : isNegative
            ? ContentColor.danger
            : ContentColor.second;
    final netBg = isPositive
        ? BgColor.successLight
        : isNegative
            ? BgColor.dangerLight
            : BgColor.third;
    final netBadgeText = isPositive
        ? AppStrings.personStatusReceivable
        : isNegative
            ? AppStrings.personStatusDebt
            : AppStrings.personStatusSettled;

    return UiCard.medium(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: BgColor.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: IconColor.primary,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Expanded(
                child: UiText.t5(
                  text: AppStrings.personNetSummaryLabel,
                  color: ContentColor.first,
                  maxLines: 1,
                  textOverflow: TextOverflow.ellipsis,
                ),
              ),
              const UiSpace.horizontal(space: Space.s6),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: netBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: UiText.tiny(
                  text: netBadgeText,
                  color: netColor,
                ),
              ),
            ],
          ),
          const UiSpace.vertical(space: Space.s10),
          Container(
            padding: const EdgeInsetsDirectional.all(12),
            decoration: BoxDecoration(
              color: BgColor.third,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: BorderColor.first),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: UiText.t1(
                        text: controller.formatAmount(net.abs()),
                        color: netColor,
                      ),
                    ),
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: BgColor.second,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: UiText.tiny(
                    text:
                        '${JalaliDateUtils.toPersianDigits('${controller.persons.length}')} شخص',
                    color: ContentColor.second,
                  ),
                ),
              ],
            ),
          ),
          const UiSpace.vertical(space: Space.s10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(10),
                    decoration: BoxDecoration(
                      color: BgColor.successLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: BorderColor.success.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.arrow_upward_rounded,
                              size: 14,
                              color: IconColor.success,
                            ),
                            const UiSpace.horizontal(space: Space.s4),
                            Expanded(
                              child: UiText.tiny(
                                text: AppStrings.personsReceivableLabel,
                                color: ContentColor.second,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const UiSpace.vertical(space: Space.s4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: UiText.t4(
                            text: controller
                                .formatAmount(controller.totalReceivable),
                            color: ContentColor.success,
                          ),
                        ),
                        const UiSpace.vertical(space: Space.s2),
                        UiText.tiny(
                          text:
                              '${JalaliDateUtils.toPersianDigits('${controller.receivablePersonsCount}')} نفر',
                          color: ContentColor.third,
                        ),
                      ],
                    ),
                  ),
                ),
                const UiSpace.horizontal(space: Space.s8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(10),
                    decoration: BoxDecoration(
                      color: BgColor.dangerLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: BorderColor.danger.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.arrow_downward_rounded,
                              size: 14,
                              color: IconColor.danger,
                            ),
                            const UiSpace.horizontal(space: Space.s4),
                            Expanded(
                              child: UiText.tiny(
                                text: AppStrings.personsDebtLabel,
                                color: ContentColor.second,
                                maxLines: 1,
                                textOverflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const UiSpace.vertical(space: Space.s4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: UiText.t4(
                            text: controller.formatAmount(controller.totalDebt),
                            color: ContentColor.danger,
                          ),
                        ),
                        const UiSpace.vertical(space: Space.s2),
                        UiText.tiny(
                          text:
                              '${JalaliDateUtils.toPersianDigits('${controller.debtorPersonsCount}')} نفر',
                          color: ContentColor.third,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonCardWidget extends StatelessWidget {
  final PersonEntity person;
  final String formattedBalance;
  final bool canSettle;
  final VoidCallback onTap;
  final VoidCallback onSettle;
  final VoidCallback onEdit;

  const _PersonCardWidget({
    required this.person,
    required this.formattedBalance,
    required this.canSettle,
    required this.onTap,
    required this.onSettle,
    required this.onEdit,
  });

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '؟';
    return trimmed.substring(0, 1);
  }

  IconData _groupIcon(PersonGroupTag group) {
    return switch (group) {
      PersonGroupTag.family => Icons.family_restroom_rounded,
      PersonGroupTag.friend => Icons.group_outlined,
      PersonGroupTag.colleague => Icons.work_outline_rounded,
      PersonGroupTag.shop => Icons.storefront_outlined,
      PersonGroupTag.other => Icons.person_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isReceivable = person.netBalance > 0;
    final isDebt = person.netBalance < 0;
    final statusColor = isReceivable
        ? ContentColor.success
        : isDebt
            ? ContentColor.danger
            : ContentColor.second;
    final statusStripe = isReceivable
        ? BgColor.success
        : isDebt
            ? BgColor.danger
            : BorderColor.first;
    final statusBg = isReceivable
        ? BgColor.successLight
        : isDebt
            ? BgColor.dangerLight
            : BgColor.third;
    final statusLabel = isReceivable
        ? AppStrings.personsFilterOwesMe
        : isDebt
            ? AppStrings.personsFilterIOwe
            : AppStrings.personsFilterSettled;
    final cardPadding = UiConstantsOfCard.medium.padding;
    final cardRadius = UiConstantsOfCard.medium.borderRadius;

    return UiCard.medium(
      zeroPadding: true,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(cardRadius),
        child: Stack(
          children: [
            PositionedDirectional(
              top: 0,
              bottom: 0,
              start: 0,
              width: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(color: statusStripe),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                cardPadding + 4,
                cardPadding,
                cardPadding,
                cardPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Header Row: Avatar + Name/Meta + Status Pill ──
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: UiText.t3(
                          text: _initials(person.name),
                          color: statusColor,
                        ),
                      ),
                      const UiSpace.horizontal(space: Space.s10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            UiText.t4(
                              text: person.name,
                              color: ContentColor.first,
                              maxLines: 1,
                              textOverflow: TextOverflow.ellipsis,
                            ),
                            const UiSpace.vertical(space: Space.s4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding:
                                      const EdgeInsetsDirectional.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BgColor.third,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        _groupIcon(person.group),
                                        size: 11,
                                        color: IconColor.second,
                                      ),
                                      const UiSpace.horizontal(space: Space.s2),
                                      Flexible(
                                        child: UiText.tiny(
                                          text: person.group.label,
                                          color: ContentColor.second,
                                          maxLines: 1,
                                          textOverflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (person.openEntriesCount > 0)
                                  Container(
                                    padding:
                                        const EdgeInsetsDirectional.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: BgColor.primaryLight,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: UiText.tiny(
                                      text:
                                          '${JalaliDateUtils.toPersianDigits('${person.openEntriesCount}')} ردیف باز',
                                      color: ContentColor.primary,
                                    ),
                                  ),
                                if (person.phone != null &&
                                    person.phone!.trim().isNotEmpty)
                                  UiText.tiny(
                                    text: CurrencyFormatter.toPersianDigits(
                                      person.phone!.trim(),
                                    ),
                                    color: ContentColor.third,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const UiSpace.horizontal(space: Space.s8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 108),
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: UiText.tiny(
                              text: statusLabel,
                              color: statusColor,
                              maxLines: 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const UiSpace.vertical(space: Space.s12),

                  // ── Balance Strip ──
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: statusBg.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isReceivable || isDebt) ...[
                                Icon(
                                  isReceivable
                                      ? Icons.arrow_upward_rounded
                                      : Icons.arrow_downward_rounded,
                                  size: 14,
                                  color: statusColor,
                                ),
                                const UiSpace.horizontal(space: Space.s4),
                              ],
                              Flexible(
                                child: UiText.caption(
                                  text: isReceivable
                                      ? 'مانده طلب شما'
                                      : isDebt
                                          ? 'مانده بدهی شما'
                                          : 'وضعیت حساب',
                                  color: ContentColor.second,
                                  maxLines: 1,
                                  textOverflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const UiSpace.horizontal(space: Space.s8),
                        Expanded(
                          flex: 5,
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: UiText.t3(
                                text: person.netBalance == 0
                                    ? 'تسویه کامل'
                                    : formattedBalance,
                                color: statusColor,
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Aligned Footer Action Row ──
                  const UiSpace.vertical(space: Space.s12),
                  UiDivider.horizontal(color: BorderColor.divider),
                  const UiSpace.vertical(space: Space.s10),
                  Row(
                    children: [
                      if (canSettle)
                        Expanded(
                          child: _PersonCardActionButton(
                            label: isDebt
                                ? AppStrings.personSettleDebtAction
                                : AppStrings.personSettleReceivableAction,
                            icon: Icons.task_alt_rounded,
                            bgColor:
                                isDebt ? BgColor.primary : BgColor.success,
                            fgColor: isDebt
                                ? ContentColor.onPrimary
                                : ContentColor.onSuccess,
                            onPressed: onSettle,
                          ),
                        )
                      else
                        Expanded(
                          child: _PersonCardActionButton(
                            label: 'مشاهده دفتر',
                            icon: Icons.menu_book_outlined,
                            bgColor: BgColor.primaryLight,
                            fgColor: ContentColor.primary,
                            onPressed: onTap,
                          ),
                        ),
                      const UiSpace.horizontal(space: Space.s8),
                      _PersonCardActionButton(
                        label: AppStrings.edit,
                        icon: Icons.edit_outlined,
                        bgColor: BgColor.third,
                        fgColor: ContentColor.second,
                        onPressed: onEdit,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonCardActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onPressed;

  const _PersonCardActionButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: fgColor),
                const UiSpace.horizontal(space: Space.s6),
                UiText.caption(
                  text: label,
                  color: fgColor,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
