import 'package:get/get.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/persons/domain/entities/person_detail_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_entry_item_entity.dart';
import 'package:paapp/features/persons/domain/entities/person_enums.dart';
import 'package:paapp/features/persons/domain/repositories/person_repository.dart';
import 'package:paapp/features/persons/domain/usecases/close_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/create_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/delete_person_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/get_person_detail_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/reopen_settlement_period_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/sync_person_reminders_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_entry_usecase.dart';
import 'package:paapp/features/persons/domain/usecases/update_person_usecase.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';
import 'package:paapp/features/persons/presentation/services/person_statement_exporter.dart';

class PersonDetailController extends GetxController {
  final GetPersonDetailUseCase _getPersonDetailUseCase;
  final UpdatePersonUseCase _updatePersonUseCase;
  final DeletePersonUseCase _deletePersonUseCase;
  final CreatePersonEntryUseCase _createEntryUseCase;
  final UpdatePersonEntryUseCase _updateEntryUseCase;
  final DeletePersonEntryUseCase _deleteEntryUseCase;
  final CloseSettlementPeriodUseCase _closeSettlementUseCase;
  final ReopenSettlementPeriodUseCase _reopenSettlementUseCase;
  final GetActiveAccountsUseCase _getActiveAccountsUseCase;
  final SyncPersonRemindersUseCase? _syncRemindersUseCase;
  final ImageStorageService? _imageStorageService;
  final PrivacyService? _privacyService;
  final int? _initialPersonId;

  PersonDetailController({
    required GetPersonDetailUseCase getPersonDetailUseCase,
    required UpdatePersonUseCase updatePersonUseCase,
    required DeletePersonUseCase deletePersonUseCase,
    required CreatePersonEntryUseCase createEntryUseCase,
    required UpdatePersonEntryUseCase updateEntryUseCase,
    required DeletePersonEntryUseCase deleteEntryUseCase,
    required CloseSettlementPeriodUseCase closeSettlementUseCase,
    required ReopenSettlementPeriodUseCase reopenSettlementUseCase,
    required GetActiveAccountsUseCase getActiveAccountsUseCase,
    SyncPersonRemindersUseCase? syncRemindersUseCase,
    ImageStorageService? imageStorageService,
    PrivacyService? privacyService,
    int? initialPersonId,
  })  : _getPersonDetailUseCase = getPersonDetailUseCase,
        _updatePersonUseCase = updatePersonUseCase,
        _deletePersonUseCase = deletePersonUseCase,
        _createEntryUseCase = createEntryUseCase,
        _updateEntryUseCase = updateEntryUseCase,
        _deleteEntryUseCase = deleteEntryUseCase,
        _closeSettlementUseCase = closeSettlementUseCase,
        _reopenSettlementUseCase = reopenSettlementUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _imageStorageService = imageStorageService,
        _privacyService = privacyService,
        _initialPersonId = initialPersonId;

  final Rxn<PersonDetailEntity> detail = Rxn<PersonDetailEntity>();
  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();
  final RxSet<int> expandedPeriodIds = <int>{}.obs;
  final RxSet<int> expandedEntryItemIds = <int>{}.obs;
  final RxString entryFilter = 'ALL'.obs;

  int get personId {
    if (_initialPersonId != null) return _initialPersonId;
    final args = Get.arguments;
    if (args is int) return args;
    return 0;
  }

  ImageStorageService? get imageStorageService => _imageStorageService;

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  String accountNameById(int? accountId) {
    if (accountId == null) return '';
    for (final acc in activeAccounts) {
      if (acc.id == accountId) return acc.name;
    }
    return 'حساب بانکی';
  }

  void setEntryFilter(String filter) {
    if (entryFilter.value == filter) return;
    entryFilter.value = filter;
  }

  List<PersonEntryEntity> filteredOpenEntries(PersonDetailEntity data) {
    return switch (entryFilter.value) {
      'DEBT' => data.openEntries
          .where((e) => e.type == PersonEntryType.debtIncrease)
          .toList(),
      'CREDIT' => data.openEntries
          .where((e) => e.type == PersonEntryType.creditIncrease)
          .toList(),
      'SETTLEMENT' =>
        data.openEntries.where((e) => e.type.isSettlement).toList(),
      _ => data.openEntries,
    };
  }

  @override
  void onInit() {
    super.onInit();
    loadDetail();
  }

  Future<void> loadDetail() async {
    final id = personId;
    if (id <= 0) {
      errorMessage.value = 'شناسه شخص نامعتبر است';
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    final accountsFuture = _getActiveAccountsUseCase();
    final detailResult = await _getPersonDetailUseCase(id);
    final accountsResult = await accountsFuture;

    if (accountsResult case Success<List<AccountEntity>>(data: final accs)) {
      activeAccounts.assignAll(accs);
    }

    switch (detailResult) {
      case Success(:final data):
        detail.value = data;
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  void togglePeriodExpanded(int checkpointId) {
    if (expandedPeriodIds.contains(checkpointId)) {
      expandedPeriodIds.remove(checkpointId);
    } else {
      expandedPeriodIds.add(checkpointId);
    }
  }

  void toggleEntryItemsExpanded(int entryId) {
    if (expandedEntryItemIds.contains(entryId)) {
      expandedEntryItemIds.remove(entryId);
    } else {
      expandedEntryItemIds.add(entryId);
    }
  }

  Future<Result<void>> updatePerson(UpdatePersonParams params) async {
    isSubmitting.value = true;
    final res = await _updatePersonUseCase(params);
    isSubmitting.value = false;
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<void>> deletePerson() async {
    final id = personId;
    if (id <= 0) {
      return const Err(ValidationFailure('شناسه شخص نامعتبر است'));
    }
    isSubmitting.value = true;
    final res = await _deletePersonUseCase(id);
    isSubmitting.value = false;
    if (res is Success<void>) {
      await _syncRemindersUseCase?.call();
      _refreshExternalControllers();
    }
    return res;
  }

  Future<Result<void>> saveSettlement({
    int? existingEntryId,
    required PersonEntryType type,
    required int amount,
    required String title,
    String? note,
    required int entryDate,
    String? trackingCode,
    String? existingReceiptPath,
    String? localReceiptSourcePath,
    bool removeExistingReceipt = false,
    int? accountId,
    int? targetEntryId,
    bool closePeriodAfterSettle = false,
  }) async {
    final res = await saveEntry(
      existingEntryId: existingEntryId,
      type: type,
      amount: amount,
      title: title,
      note: note,
      entryDate: entryDate,
      trackingCode: trackingCode,
      existingReceiptPath: existingReceiptPath,
      localReceiptSourcePath: localReceiptSourcePath,
      removeExistingReceipt: removeExistingReceipt,
      accountId: accountId,
      targetEntryId: targetEntryId,
    );
    if (res is Success<void> &&
        existingEntryId == null &&
        closePeriodAfterSettle) {
      await closeSettlementPeriod();
    }
    return res;
  }

  Future<Result<void>> saveEntry({
    int? existingEntryId,
    required PersonEntryType type,
    required int amount,
    required String title,
    String? note,
    required int entryDate,
    int? dueDate,
    String? trackingCode,
    String? existingReceiptPath,
    String? localReceiptSourcePath,
    bool removeExistingReceipt = false,
    int? accountId,
    int? targetEntryId,
    List<PersonEntryItemEntity> items = const [],
  }) async {
    final id = personId;
    if (id <= 0) {
      return const Err(ValidationFailure('شناسه شخص نامعتبر است'));
    }

    isSubmitting.value = true;
    String? resolvedReceiptPath =
        removeExistingReceipt ? null : existingReceiptPath;
    String? newlySavedReceiptPath;

    try {
      if (localReceiptSourcePath != null &&
          localReceiptSourcePath.trim().isNotEmpty &&
          _imageStorageService != null) {
        final compressed = await _imageStorageService.saveCompressedReceipt(
          localReceiptSourcePath,
        );
        if (compressed != null) {
          resolvedReceiptPath = compressed;
          newlySavedReceiptPath = compressed;
        }
      }

      if (existingEntryId == null) {
        final createRes = await _createEntryUseCase(
          CreatePersonEntryParams(
            personId: id,
            type: type,
            amount: amount,
            title: title,
            note: note,
            entryDate: entryDate,
            dueDate: dueDate,
            trackingCode: trackingCode,
            receiptPath: resolvedReceiptPath,
            accountId: accountId,
            targetEntryId: targetEntryId,
            items: items,
          ),
        );
        switch (createRes) {
          case Err(:final failure):
            if (newlySavedReceiptPath != null) {
              await _imageStorageService?.deleteReceipt(newlySavedReceiptPath);
            }
            return Err(failure);
          case Success():
            if (dueDate != null && Get.isRegistered<NotificationService>()) {
              await Get.find<NotificationService>().requestPermissionsIfNeeded();
            }
            await _afterMutation();
            return const Success(null);
        }
      } else {
        final updateRes = await _updateEntryUseCase(
          UpdatePersonEntryParams(
            id: existingEntryId,
            personId: id,
            type: type,
            amount: amount,
            title: title,
            note: note,
            entryDate: entryDate,
            dueDate: dueDate,
            trackingCode: trackingCode,
            receiptPath: resolvedReceiptPath,
            accountId: accountId,
            items: items,
          ),
        );
        switch (updateRes) {
          case Err(:final failure):
            if (newlySavedReceiptPath != null) {
              await _imageStorageService?.deleteReceipt(newlySavedReceiptPath);
            }
            return Err(failure);
          case Success():
            if (dueDate != null && Get.isRegistered<NotificationService>()) {
              await Get.find<NotificationService>().requestPermissionsIfNeeded();
            }
            await _afterMutation();
            return const Success(null);
        }
      }
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> deleteEntry(int entryId) async {
    isSubmitting.value = true;
    final res = await _deleteEntryUseCase(entryId);
    isSubmitting.value = false;
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<int>> closeSettlementPeriod({String? note}) async {
    final id = personId;
    if (id <= 0) {
      return const Err(ValidationFailure('شناسه شخص نامعتبر است'));
    }
    isSubmitting.value = true;
    final res = await _closeSettlementUseCase(personId: id, note: note);
    isSubmitting.value = false;
    if (res is Success<int>) {
      await _afterMutation();
    }
    return res;
  }

  Future<Result<void>> reopenSettlementPeriod(int checkpointId) async {
    final id = personId;
    if (id <= 0) {
      return const Err(ValidationFailure('شناسه شخص نامعتبر است'));
    }
    isSubmitting.value = true;
    final res = await _reopenSettlementUseCase(
      personId: id,
      checkpointId: checkpointId,
    );
    isSubmitting.value = false;
    if (res is Success<void>) {
      await _afterMutation();
    }
    return res;
  }

  Future<void> exportPdf() async {
    final current = detail.value;
    if (current == null) return;
    await PersonStatementExporter.sharePdf(current);
  }

  Future<void> exportImage() async {
    final current = detail.value;
    if (current == null) return;
    await PersonStatementExporter.shareImage(current);
  }

  Future<void> _afterMutation() async {
    await _syncRemindersUseCase?.call();
    await loadDetail();
    _refreshExternalControllers();
  }

  void _refreshExternalControllers() {
    if (Get.isRegistered<PersonsController>()) {
      Get.find<PersonsController>().loadPersons();
    }
    if (Get.isRegistered<AccountsController>()) {
      Get.find<AccountsController>().loadAccounts();
    }
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadSummary();
    }
  }
}
