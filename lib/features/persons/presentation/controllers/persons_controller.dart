import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_usecase.dart';

enum PersonsListFilter {
  all,
  owesMe,
  iOwe,
  settled;

  String get label => switch (this) {
    PersonsListFilter.all => AppStrings.filterAll,
    PersonsListFilter.owesMe => AppStrings.personsFilterOwesMe,
    PersonsListFilter.iOwe => AppStrings.personsFilterIOwe,
    PersonsListFilter.settled => AppStrings.personsFilterSettled,
  };
}

class PersonsController extends GetxController {
  final GetAllPersonsUseCase _getAllPersonsUseCase;
  final CreatePersonUseCase? _createPersonUseCase;
  final UpdatePersonUseCase? _updatePersonUseCase;
  final DeletePersonUseCase? _deletePersonUseCase;
  final SyncPersonRemindersUseCase? _syncRemindersUseCase;
  final PrivacyService? _privacyService;

  PersonsController({
    required GetAllPersonsUseCase getAllPersonsUseCase,
    CreatePersonUseCase? createPersonUseCase,
    UpdatePersonUseCase? updatePersonUseCase,
    DeletePersonUseCase? deletePersonUseCase,
    SyncPersonRemindersUseCase? syncRemindersUseCase,
    PrivacyService? privacyService,
  })  : _getAllPersonsUseCase = getAllPersonsUseCase,
        _createPersonUseCase = createPersonUseCase,
        _updatePersonUseCase = updatePersonUseCase,
        _deletePersonUseCase = deletePersonUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _privacyService = privacyService;

  final TextEditingController searchController = TextEditingController();

  final RxList<PersonEntity> persons = <PersonEntity>[].obs;
  final RxString searchQuery = ''.obs;
  final Rx<PersonsListFilter> selectedFilter = PersonsListFilter.all.obs;
  final Rxn<PersonGroupTag> selectedGroupFilter = Rxn<PersonGroupTag>();
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  int get totalReceivable => persons
      .where((p) => p.netBalance > 0)
      .fold<int>(0, (sum, p) => sum + p.netBalance);

  int get totalDebt => persons
      .where((p) => p.netBalance < 0)
      .fold<int>(0, (sum, p) => sum + p.netBalance.abs());

  List<PersonEntity> get displayedPersons {
    final query = CurrencyFormatter.toEnglishDigits(
      searchQuery.value.trim().toLowerCase(),
    );
    final filter = selectedFilter.value;
    final groupFilter = selectedGroupFilter.value;

    return persons.where((person) {
      final matchesFilter = switch (filter) {
        PersonsListFilter.all => true,
        PersonsListFilter.owesMe => person.netBalance > 0,
        PersonsListFilter.iOwe => person.netBalance < 0,
        PersonsListFilter.settled => person.netBalance == 0,
      };
      if (!matchesFilter) return false;
      if (groupFilter != null && person.group != groupFilter) return false;
      if (query.isEmpty) return true;

      final nameMatch = person.name.toLowerCase().contains(query);
      final phoneMatch = CurrencyFormatter.toEnglishDigits(
        person.phone ?? '',
      ).toLowerCase().contains(query);
      final cardMatch = CurrencyFormatter.toEnglishDigits(
        person.cardNumber ?? '',
      ).toLowerCase().contains(query);
      final groupMatch = person.group.label.toLowerCase().contains(query);
      return nameMatch || phoneMatch || cardMatch || groupMatch;
    }).toList();
  }

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  @override
  void onInit() {
    super.onInit();
    loadPersons();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  void setSearchQuery(String value) {
    if (searchQuery.value == value) return;
    searchQuery.value = value;
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
  }

  void setFilter(PersonsListFilter filter) {
    if (selectedFilter.value == filter) return;
    selectedFilter.value = filter;
  }

  void setGroupFilter(PersonGroupTag? tag) {
    if (selectedGroupFilter.value == tag) {
      selectedGroupFilter.value = null;
    } else {
      selectedGroupFilter.value = tag;
    }
  }

  Future<void> loadPersons() async {
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _getAllPersonsUseCase();
    switch (result) {
      case Success(:final data):
        persons.assignAll(data);
        await _syncRemindersUseCase?.call();
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  Future<Result<int>> createPerson(CreatePersonParams params) async {
    final useCase = _createPersonUseCase;
    if (useCase == null) {
      return const Err(
        UnexpectedFailure('امکان انجام این عملیات در دسترس نیست'),
      );
    }
    isSubmitting.value = true;
    final res = await useCase(params);
    isSubmitting.value = false;
    if (res is Success<int>) {
      await loadPersons();
      _refreshDashboard();
    }
    return res;
  }

  Future<Result<void>> updatePerson(UpdatePersonParams params) async {
    final useCase = _updatePersonUseCase;
    if (useCase == null) {
      return const Err(
        UnexpectedFailure('امکان انجام این عملیات در دسترس نیست'),
      );
    }
    isSubmitting.value = true;
    final res = await useCase(params);
    isSubmitting.value = false;
    if (res is Success<void>) {
      await loadPersons();
      _refreshDashboard();
    }
    return res;
  }

  Future<Result<void>> deletePerson(int personId) async {
    final useCase = _deletePersonUseCase;
    if (useCase == null) {
      return const Err(
        UnexpectedFailure('امکان انجام این عملیات در دسترس نیست'),
      );
    }
    isSubmitting.value = true;
    final res = await useCase(personId);
    isSubmitting.value = false;
    if (res is Success<void>) {
      await loadPersons();
      _refreshDashboard();
    }
    return res;
  }

  void _refreshDashboard() {
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadSummary();
    }
  }
}
