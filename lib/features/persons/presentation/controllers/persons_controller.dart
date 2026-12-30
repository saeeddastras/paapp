import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/close_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_usecase.dart';
import 'package:paapp/features/persons/presentation/controllers/person_detail_controller.dart';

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
  final CreatePersonEntryUseCase? _createPersonEntryUseCase;
  final CloseSettlementPeriodUseCase? _closeSettlementPeriodUseCase;
  final GetActiveAccountsUseCase? _getActiveAccountsUseCase;
  final SyncPersonRemindersUseCase? _syncRemindersUseCase;
  final ImageStorageService? _imageStorageService;
  final PrivacyService? _privacyService;

  PersonsController({
    required GetAllPersonsUseCase getAllPersonsUseCase,
    CreatePersonUseCase? createPersonUseCase,
    UpdatePersonUseCase? updatePersonUseCase,
    DeletePersonUseCase? deletePersonUseCase,
    CreatePersonEntryUseCase? createPersonEntryUseCase,
    CloseSettlementPeriodUseCase? closeSettlementPeriodUseCase,
    GetActiveAccountsUseCase? getActiveAccountsUseCase,
    SyncPersonRemindersUseCase? syncRemindersUseCase,
    ImageStorageService? imageStorageService,
    PrivacyService? privacyService,
  })  : _getAllPersonsUseCase = getAllPersonsUseCase,
        _createPersonUseCase = createPersonUseCase,
        _updatePersonUseCase = updatePersonUseCase,
        _deletePersonUseCase = deletePersonUseCase,
        _createPersonEntryUseCase = createPersonEntryUseCase,
        _closeSettlementPeriodUseCase = closeSettlementPeriodUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _imageStorageService = imageStorageService,
        _privacyService = privacyService;

  final TextEditingController searchController = TextEditingController();

  final RxList<PersonEntity> persons = <PersonEntity>[].obs;
  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxString searchQuery = ''.obs;
  final Rx<PersonsListFilter> selectedFilter = PersonsListFilter.all.obs;
  final Rxn<PersonGroupTag> selectedGroupFilter = Rxn<PersonGroupTag>();
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  ImageStorageService? get imageStorageService => _imageStorageService;

  bool get canSettleDirectly => _createPersonEntryUseCase != null;

  int get totalReceivable => persons
      .where((p) => p.netBalance > 0)
      .fold<int>(0, (sum, p) => sum + p.netBalance);

  int get totalDebt => persons
      .where((p) => p.netBalance < 0)
      .fold<int>(0, (sum, p) => sum + p.netBalance.abs());

  int get netLedgerBalance => totalReceivable - totalDebt;

  int get receivablePersonsCount =>
      persons.where((p) => p.netBalance > 0).length;

  int get debtorPersonsCount => persons.where((p) => p.netBalance < 0).length;

  int get settledPersonsCount =>
      persons.where((p) => p.netBalance == 0).length;

  int countForFilter(PersonsListFilter filter) => switch (filter) {
    PersonsListFilter.all => persons.length,
    PersonsListFilter.owesMe => receivablePersonsCount,
    PersonsListFilter.iOwe => debtorPersonsCount,
    PersonsListFilter.settled => settledPersonsCount,
  };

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

    final accountsFuture = _getActiveAccountsUseCase?.call();
    final result = await _getAllPersonsUseCase();
    if (accountsFuture != null) {
      final accountsRes = await accountsFuture;
      if (accountsRes case Success<List<AccountEntity>>(data: final accs)) {
        activeAccounts.assignAll(accs);
      }
    }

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
      _refreshExternalControllers();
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
      _refreshExternalControllers();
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
      _refreshExternalControllers();
    }
    return res;
  }

  Future<Result<void>> settlePerson({
    required int personId,
    required PersonEntryType type,
    required int amount,
    required String title,
    required int entryDate,
    String? note,
    String? trackingCode,
    String? localReceiptSourcePath,
    int? accountId,
    bool closePeriodAfterSettle = false,
  }) async {
    final createEntry = _createPersonEntryUseCase;
    if (createEntry == null) {
      return const Err(
        UnexpectedFailure('امکان انجام این عملیات در دسترس نیست'),
      );
    }

    isSubmitting.value = true;
    String? savedReceiptPath;
    try {
      if (localReceiptSourcePath != null &&
          localReceiptSourcePath.trim().isNotEmpty &&
          _imageStorageService != null) {
        savedReceiptPath = await _imageStorageService.saveCompressedReceipt(
          localReceiptSourcePath,
        );
      }

      final res = await createEntry(
        CreatePersonEntryParams(
          personId: personId,
          type: type,
          amount: amount,
          title: title,
          note: note,
          entryDate: entryDate,
          trackingCode: trackingCode,
          receiptPath: savedReceiptPath,
          accountId: accountId,
        ),
      );

      switch (res) {
        case Err(:final failure):
          if (savedReceiptPath != null) {
            await _imageStorageService?.deleteReceipt(savedReceiptPath);
          }
          return Err(failure);
        case Success():
          if (closePeriodAfterSettle && _closeSettlementPeriodUseCase != null) {
            await _closeSettlementPeriodUseCase(personId: personId);
          }
          await loadPersons();
          _refreshExternalControllers(detailPersonId: personId);
          return const Success(null);
      }
    } finally {
      isSubmitting.value = false;
    }
  }

  void _refreshExternalControllers({int? detailPersonId}) {
    if (Get.isRegistered<AccountsController>()) {
      Get.find<AccountsController>().loadAccounts();
    }
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadSummary();
    }
    if (detailPersonId != null && Get.isRegistered<PersonDetailController>()) {
      final detailCtrl = Get.find<PersonDetailController>();
      if (detailCtrl.personId == detailPersonId) {
        detailCtrl.loadDetail();
      }
    }
  }
}
