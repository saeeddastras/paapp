import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/image_storage_service.dart';
import 'package:paapp/core/services/notification_service.dart';
import 'package:paapp/core/services/privacy_service.dart';
import 'package:paapp/core/utils/currency_formatter.dart';
import 'package:paapp/features/accounts/domain/entities/account_entity.dart';
import 'package:paapp/features/accounts/domain/usecases/get_active_accounts_usecase.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_coverage_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_entity.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/domain/repositories/cheque_repository.dart';
import 'package:paapp/features/cheques/domain/services/cheque_coverage_calculator.dart';
import 'package:paapp/features/cheques/domain/usecases/bounce_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/create_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/delete_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/get_all_cheques_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/pass_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/return_cheque_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/revert_cheque_to_pending_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/sync_cheque_reminders_usecase.dart';
import 'package:paapp/features/cheques/domain/usecases/update_cheque_usecase.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/persons/domain/entities/person_entity.dart';
import 'package:paapp/features/persons/domain/usecases/get_all_persons_usecase.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';

class ChequesController extends GetxController {
  final GetAllChequesUseCase _getAllChequesUseCase;
  final CreateChequeUseCase _createChequeUseCase;
  final UpdateChequeUseCase _updateChequeUseCase;
  final PassChequeUseCase _passChequeUseCase;
  final BounceChequeUseCase _bounceChequeUseCase;
  final ReturnChequeUseCase _returnChequeUseCase;
  final RevertChequeToPendingUseCase _revertToPendingUseCase;
  final DeleteChequeUseCase _deleteChequeUseCase;
  final SyncChequeRemindersUseCase _syncRemindersUseCase;
  final GetActiveAccountsUseCase _getActiveAccountsUseCase;
  final GetAllPersonsUseCase _getAllPersonsUseCase;
  final ImageStorageService _imageStorageService;
  final PrivacyService? _privacyService;

  ChequesController({
    required GetAllChequesUseCase getAllChequesUseCase,
    required CreateChequeUseCase createChequeUseCase,
    required UpdateChequeUseCase updateChequeUseCase,
    required PassChequeUseCase passChequeUseCase,
    required BounceChequeUseCase bounceChequeUseCase,
    required ReturnChequeUseCase returnChequeUseCase,
    required RevertChequeToPendingUseCase revertToPendingUseCase,
    required DeleteChequeUseCase deleteChequeUseCase,
    required SyncChequeRemindersUseCase syncRemindersUseCase,
    required GetActiveAccountsUseCase getActiveAccountsUseCase,
    required GetAllPersonsUseCase getAllPersonsUseCase,
    required ImageStorageService imageStorageService,
    PrivacyService? privacyService,
  })  : _getAllChequesUseCase = getAllChequesUseCase,
        _createChequeUseCase = createChequeUseCase,
        _updateChequeUseCase = updateChequeUseCase,
        _passChequeUseCase = passChequeUseCase,
        _bounceChequeUseCase = bounceChequeUseCase,
        _returnChequeUseCase = returnChequeUseCase,
        _revertToPendingUseCase = revertToPendingUseCase,
        _deleteChequeUseCase = deleteChequeUseCase,
        _syncRemindersUseCase = syncRemindersUseCase,
        _getActiveAccountsUseCase = getActiveAccountsUseCase,
        _getAllPersonsUseCase = getAllPersonsUseCase,
        _imageStorageService = imageStorageService,
        _privacyService = privacyService;

  final RxList<ChequeEntity> allCheques = <ChequeEntity>[].obs;
  final RxList<ChequeEntity> displayedCheques = <ChequeEntity>[].obs;
  final RxList<AccountEntity> activeAccounts = <AccountEntity>[].obs;
  final RxList<PersonEntity> persons = <PersonEntity>[].obs;
  final RxList<ChequeCoverageEntity> coverageWarnings =
      <ChequeCoverageEntity>[].obs;

  final Rx<ChequeFilter> selectedFilter = ChequeFilter.all.obs;
  final RxString searchQuery = ''.obs;
  final TextEditingController searchController = TextEditingController();

  final RxInt issuedPendingTotal = 0.obs;
  final RxInt receivedPendingTotal = 0.obs;
  final RxInt overdueOrBouncedCount = 0.obs;
  final RxInt pendingChequesCount = 0.obs;
  final RxInt unregisteredSayadCount = 0.obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  ImageStorageService get imageStorageService => _imageStorageService;

  @override
  void onInit() {
    super.onInit();
    loadCheques();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  String formatAmount(int amount, {bool withCurrency = true}) {
    if (_privacyService != null) {
      return _privacyService.formatAmount(amount, withCurrency: withCurrency);
    }
    return CurrencyFormatter.format(amount, withCurrency: withCurrency);
  }

  String? accountNameFor(int? accountId) {
    if (accountId == null) return null;
    for (final a in activeAccounts) {
      if (a.id == accountId) return a.name;
    }
    return null;
  }

  String? personNameFor(int? personId) {
    if (personId == null) return null;
    for (final p in persons) {
      if (p.id == personId) return p.name;
    }
    return null;
  }

  ChequeEntity? findActiveChequeForInstallment(int installmentId) {
    for (final ch in allCheques) {
      if (ch.installmentId == installmentId &&
          (ch.status.isPending || ch.status.isBounced)) {
        return ch;
      }
    }
    return null;
  }

  ChequeEntity? findActiveChequeForBillOccurrence(int billOccurrenceId) {
    for (final ch in allCheques) {
      if (ch.billOccurrenceId == billOccurrenceId &&
          (ch.status.isPending || ch.status.isBounced)) {
        return ch;
      }
    }
    return null;
  }

  Future<void> loadCheques() async {
    isLoading.value = true;
    errorMessage.value = null;

    final chequesFuture = _getAllChequesUseCase();
    final accountsFuture = _getActiveAccountsUseCase();
    final personsFuture = _getAllPersonsUseCase();

    final accountsRes = await accountsFuture;
    if (accountsRes case Success(:final data)) {
      activeAccounts.assignAll(data);
    }

    final personsRes = await personsFuture;
    if (personsRes case Success(:final data)) {
      persons.assignAll(data);
    }

    final chequesRes = await chequesFuture;
    switch (chequesRes) {
      case Success(:final data):
        allCheques.assignAll(data);
        _recomputeMetrics();
        _applyFilters();
        await _syncRemindersUseCase();
      case Err(:final failure):
        errorMessage.value = failure.message;
    }

    isLoading.value = false;
  }

  void setFilter(ChequeFilter filter) {
    selectedFilter.value = filter;
    _applyFilters();
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
    _applyFilters();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery.value = '';
    _applyFilters();
  }

  Future<Result<int>> createCheque({
    required ChequeType type,
    String? sayadiId,
    required int amount,
    required int dueDateEpoch,
    required String bankName,
    int? accountId,
    int? personId,
    int? installmentId,
    int? billOccurrenceId,
    bool isSayadRegistered = true,
    String? localReceiptSourcePath,
    String? note,
  }) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    String? storedPath;
    try {
      if (localReceiptSourcePath != null &&
          localReceiptSourcePath.trim().isNotEmpty) {
        storedPath = await _imageStorageService.saveCompressedReceipt(
          localReceiptSourcePath,
        );
      }

      final res = await _createChequeUseCase(
        CreateChequeParams(
          type: type,
          sayadiId: sayadiId,
          amount: amount,
          dueDateEpoch: dueDateEpoch,
          bankName: bankName,
          accountId: accountId,
          personId: personId,
          installmentId: installmentId,
          billOccurrenceId: billOccurrenceId,
          isSayadRegistered: isSayadRegistered,
          receiptPath: storedPath,
          note: note,
        ),
      );
      if (res is Success<int>) {
        await _afterMutation();
      } else if (storedPath != null) {
        await _imageStorageService.deleteReceipt(storedPath);
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> updateCheque({
    required int chequeId,
    required ChequeType type,
    String? sayadiId,
    required int amount,
    required int dueDateEpoch,
    required String bankName,
    int? accountId,
    int? personId,
    bool isSayadRegistered = true,
    String? localReceiptSourcePath,
    bool clearReceiptPath = false,
    String? note,
  }) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    String? storedPath;
    try {
      if (localReceiptSourcePath != null &&
          localReceiptSourcePath.trim().isNotEmpty) {
        storedPath = await _imageStorageService.saveCompressedReceipt(
          localReceiptSourcePath,
        );
      }

      final res = await _updateChequeUseCase(
        UpdateChequeParams(
          chequeId: chequeId,
          type: type,
          sayadiId: sayadiId,
          amount: amount,
          dueDateEpoch: dueDateEpoch,
          bankName: bankName,
          accountId: accountId,
          personId: personId,
          isSayadRegistered: isSayadRegistered,
          receiptPath: storedPath,
          clearReceiptPath: clearReceiptPath,
          note: note,
        ),
      );
      if (res is Success<void>) {
        await _afterMutation();
      } else if (storedPath != null) {
        await _imageStorageService.deleteReceipt(storedPath);
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> passCheque({
    required int chequeId,
    required int accountId,
    required int passDateEpoch,
    String? note,
  }) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await _passChequeUseCase(
        PassChequeParams(
          chequeId: chequeId,
          accountId: accountId,
          passDateEpoch: passDateEpoch,
          note: note,
        ),
      );
      if (res is Success<void>) {
        await _afterMutation(refreshCommitments: true);
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> bounceCheque(int chequeId, {String? note}) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await _bounceChequeUseCase(chequeId, note: note);
      if (res is Success<void>) {
        await _afterMutation();
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> returnCheque(int chequeId, {String? note}) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await _returnChequeUseCase(chequeId, note: note);
      if (res is Success<void>) {
        await _afterMutation();
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> revertToPending(int chequeId) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await _revertToPendingUseCase(chequeId);
      if (res is Success<void>) {
        await _afterMutation(refreshCommitments: true);
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<Result<void>> deleteCheque(int chequeId) async {
    if (isSubmitting.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است'));
    }
    isSubmitting.value = true;
    try {
      final res = await _deleteChequeUseCase(chequeId);
      if (res is Success<void>) {
        await _afterMutation();
      }
      return res;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> _afterMutation({bool refreshCommitments = false}) async {
    if (Get.isRegistered<NotificationService>()) {
      await Get.find<NotificationService>().requestPermissionsIfNeeded();
    }
    await _syncRemindersUseCase();
    await loadCheques();
    if (Get.isRegistered<DashboardController>()) {
      await Get.find<DashboardController>().loadSummary();
    }
    if (refreshCommitments) {
      if (Get.isRegistered<InstallmentsController>()) {
        await Get.find<InstallmentsController>().loadPlans();
      }
      if (Get.isRegistered<RecurringBillsController>()) {
        await Get.find<RecurringBillsController>().loadBills();
      }
    }
  }

  void _recomputeMetrics() {
    var issuedSum = 0;
    var receivedSum = 0;
    var urgent = 0;
    var pending = 0;
    var unregistered = 0;

    for (final ch in allCheques) {
      if (ch.status.isPending) {
        pending++;
        if (ch.type.isIssued) {
          issuedSum += ch.amount;
        } else {
          receivedSum += ch.amount;
        }
        if (ch.isOverdue) urgent++;
        if (!ch.isSayadRegistered) unregistered++;
      } else if (ch.status.isBounced) {
        urgent++;
        if (ch.type.isIssued) {
          issuedSum += ch.amount;
        } else {
          receivedSum += ch.amount;
        }
        if (!ch.isSayadRegistered) unregistered++;
      }
    }

    issuedPendingTotal.value = issuedSum;
    receivedPendingTotal.value = receivedSum;
    overdueOrBouncedCount.value = urgent;
    pendingChequesCount.value = pending;
    unregisteredSayadCount.value = unregistered;

    coverageWarnings.assignAll(
      ChequeCoverageCalculator.calculateWarnings(
        cheques: allCheques,
        accounts: activeAccounts,
      ),
    );
  }

  void _applyFilters() {
    final query = CurrencyFormatter.toEnglishDigits(
      searchQuery.value.trim().toLowerCase(),
    );
    final filter = selectedFilter.value;

    final filtered = allCheques.where((ch) {
      final matchesFilter = switch (filter) {
        ChequeFilter.all => true,
        ChequeFilter.issued => ch.type.isIssued,
        ChequeFilter.received => ch.type.isReceived,
        ChequeFilter.pending => ch.status.isPending,
        ChequeFilter.bounced => ch.status.isBounced,
        ChequeFilter.passed => ch.status.isPassed,
        ChequeFilter.unregistered =>
          ch.isActiveCommitment && !ch.isSayadRegistered,
      };
      if (!matchesFilter) return false;

      if (query.isEmpty) return true;
      final bankMatch = ch.bankName.toLowerCase().contains(query);
      final sayadiMatch = CurrencyFormatter.toEnglishDigits(
        ch.sayadiId ?? '',
      ).toLowerCase().contains(query);
      final noteMatch = (ch.note ?? '').toLowerCase().contains(query);
      final personMatch =
          (personNameFor(ch.personId) ?? '').toLowerCase().contains(query);
      final accountMatch =
          (accountNameFor(ch.accountId) ?? '').toLowerCase().contains(query);
      return bankMatch ||
          sayadiMatch ||
          noteMatch ||
          personMatch ||
          accountMatch;
    }).toList();

    filtered.sort((a, b) {
      final rankA = _sortRank(a);
      final rankB = _sortRank(b);
      if (rankA != rankB) return rankA.compareTo(rankB);
      return a.dueDate.compareTo(b.dueDate);
    });

    displayedCheques.assignAll(filtered);
  }

  int _sortRank(ChequeEntity ch) {
    if (ch.status.isBounced) return 0;
    if (ch.status.isPending) return 1;
    if (ch.status.isPassed) return 2;
    return 3;
  }
}
