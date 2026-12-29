import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/core/utils/jalali_date_utils.dart';
import 'package:paapp/core/widgets/empty_state_widget.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';
import 'package:paapp/features/persons/presentation/widgets/add_edit_person_sheet_widget.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/widgets.dart';
import 'package:ui_kit/widgets/ui_app_bar.dart';
import 'package:ui_kit/widgets/ui_card.dart';
import 'package:ui_kit/widgets/ui_content_area.dart';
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
          actions: [
            IconButton(
              onPressed: () => _openCreatePerson(context),
              tooltip: AppStrings.addPersonTitle,
              icon: Icon(
                Icons.person_add_alt_1_outlined,
                color: IconColor.first,
              ),
            ),
          ],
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const UiSpace.vertical(space: Space.s8),
              Obx(() {
                if (controller.persons.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    const UiSpace.vertical(space: Space.s8),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: PersonsListFilter.values.length,
                        separatorBuilder: (_, _) =>
                            const UiSpace.horizontal(space: Space.s6),
                        itemBuilder: (_, index) {
                          final filter = PersonsListFilter.values[index];
                          final isSelected =
                              controller.selectedFilter.value == filter;
                          return ChoiceChip(
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            label: UiText.caption(
                              text: filter.label,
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
                                  : BorderColor.first,
                            ),
                            onSelected: (_) => controller.setFilter(filter),
                          );
                        },
                      ),
                    ),
                    const UiSpace.vertical(space: Space.s8),
                  ],
                );
              }),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.loadPersons,
                  child: Obx(() {
                    if (controller.isLoading.value &&
                        controller.persons.isEmpty) {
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
                      return const EmptyStateWidget(
                        message: AppStrings.noPersonsEmpty,
                      );
                    }
                    final visible = controller.displayedPersons;
                    if (visible.isEmpty) {
                      return Center(
                        child: UiCard.medium(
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
                      );
                    }
                    return ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsetsDirectional.only(
                        top: 4,
                        bottom: 88,
                      ),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) =>
                          const UiSpace.vertical(space: Space.s8),
                      itemBuilder: (_, index) {
                        final person = visible[index];
                        return _PersonCardWidget(
                          person: person,
                          formattedBalance: controller.formatAmount(
                            person.netBalance.abs(),
                          ),
                          onTap: () => _openPersonDetail(person),
                          onLongPress: () => _openEditPerson(context, person),
                        );
                      },
                    );
                  }),
                ),
              ),
            ],
          ),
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
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: UiCard.medium(
              color: BgColor.successLight,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.caption(
                      text: AppStrings.personsReceivableLabel,
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const UiSpace.vertical(space: Space.s4),
                    UiText.t4(
                      text: controller.formatAmount(controller.totalReceivable),
                      color: ContentColor.success,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const UiSpace.horizontal(space: Space.s8),
          Expanded(
            child: UiCard.medium(
              color: BgColor.dangerLight,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiText.caption(
                      text: AppStrings.personsDebtLabel,
                      color: ContentColor.second,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const UiSpace.vertical(space: Space.s4),
                    UiText.t4(
                      text: controller.formatAmount(controller.totalDebt),
                      color: ContentColor.danger,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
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
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _PersonCardWidget({
    required this.person,
    required this.formattedBalance,
    required this.onTap,
    required this.onLongPress,
  });

  String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '؟';
    return trimmed.substring(0, 1);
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

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(14),
      child: UiCard.medium(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(10),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: statusBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: UiText.t3(
                  text: _initials(person.name),
                  color: statusColor,
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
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
                    const UiSpace.vertical(space: Space.s2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: BgColor.third,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: UiText.tiny(
                            text: person.group.label,
                            color: ContentColor.second,
                          ),
                        ),
                        if (person.openEntriesCount > 0)
                          UiText.tiny(
                            text:
                                '${JalaliDateUtils.toPersianDigits('${person.openEntriesCount}')} ردیف باز',
                            color: ContentColor.third,
                          ),
                        if (person.phone != null &&
                            person.phone!.trim().isNotEmpty)
                          UiText.tiny(
                            text: CurrencyFormatter.toPersianDigits(
                              person.phone!.trim(),
                            ),
                            color: ContentColor.second,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const UiSpace.horizontal(space: Space.s8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UiText.t4(
                      text: formattedBalance,
                      color: statusColor,
                      maxLines: 1,
                      textOverflow: TextOverflow.ellipsis,
                    ),
                    const UiSpace.vertical(space: Space.s4),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: UiText.caption(
                        text: statusLabel,
                        color: statusColor,
                        maxLines: 1,
                        textOverflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
