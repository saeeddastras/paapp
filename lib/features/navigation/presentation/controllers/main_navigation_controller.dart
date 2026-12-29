import 'package:get/get.dart';
import 'package:paapp/features/accounts/presentation/controllers/accounts_controller.dart';
import 'package:paapp/features/cheques/domain/entities/cheque_enums.dart';
import 'package:paapp/features/cheques/presentation/controllers/cheques_controller.dart';
import 'package:paapp/features/dashboard/presentation/controllers/dashboard_controller.dart';
import 'package:paapp/features/installments/domain/entities/installment_enums.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/persons/presentation/controllers/persons_controller.dart';
import 'package:paapp/features/recurring_bills/domain/entities/recurring_bill_enums.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';

class MainNavigationController extends GetxController {
  static const int dashboardTabIndex = 0;
  static const int accountsTabIndex = 1;
  static const int installmentsTabIndex = 2;
  static const int personsTabIndex = 3;

  final RxInt currentIndex = dashboardTabIndex.obs;

  /// `0` = Installment plans, `1` = Recurring bills, `2` = Cheques
  final RxInt commitmentsSubTabIndex = 0.obs;

  void changeTab(int index) {
    if (index < 0 || index > personsTabIndex) return;

    final previous = currentIndex.value;
    if (previous == accountsTabIndex && index != accountsTabIndex) {
      if (Get.isRegistered<AccountsController>()) {
        final accountsCtrl = Get.find<AccountsController>();
        accountsCtrl.exitSelectionMode();
        if (accountsCtrl.isReorderMode.value) {
          accountsCtrl.isReorderMode.value = false;
        }
      }
    }

    currentIndex.value = index;
    _refreshTabIfNeeded(index);
  }

  void setCommitmentsSubTab(int subIndex) {
    if (subIndex < 0 || subIndex > 2) return;
    commitmentsSubTabIndex.value = subIndex;
    if (subIndex == 0 && Get.isRegistered<InstallmentsController>()) {
      Get.find<InstallmentsController>().loadPlans();
    } else if (subIndex == 1 && Get.isRegistered<RecurringBillsController>()) {
      Get.find<RecurringBillsController>().loadBills();
    } else if (subIndex == 2 && Get.isRegistered<ChequesController>()) {
      Get.find<ChequesController>().loadCheques();
    }
  }

  void goToDashboard() => changeTab(dashboardTabIndex);

  void goToAccounts() => changeTab(accountsTabIndex);

  void goToInstallments({
    InstallmentPlanFilter? filter,
    int subTabIndex = 0,
    RecurringBillFilter? billFilter,
    ChequeFilter? chequeFilter,
  }) {
    commitmentsSubTabIndex.value = subTabIndex.clamp(0, 2);
    if (filter != null && Get.isRegistered<InstallmentsController>()) {
      Get.find<InstallmentsController>().setFilter(filter);
    }
    if (billFilter != null && Get.isRegistered<RecurringBillsController>()) {
      Get.find<RecurringBillsController>().setFilter(billFilter);
    }
    if (chequeFilter != null && Get.isRegistered<ChequesController>()) {
      Get.find<ChequesController>().setFilter(chequeFilter);
    }
    changeTab(installmentsTabIndex);
  }

  void goToPersons() => changeTab(personsTabIndex);

  void _refreshTabIfNeeded(int index) {
    switch (index) {
      case dashboardTabIndex:
        if (Get.isRegistered<DashboardController>()) {
          Get.find<DashboardController>().loadSummary();
        }
      case accountsTabIndex:
        if (Get.isRegistered<AccountsController>()) {
          final accountsCtrl = Get.find<AccountsController>();
          if (accountsCtrl.accounts.isEmpty && !accountsCtrl.isLoading.value) {
            accountsCtrl.loadAccounts();
          }
        }
      case installmentsTabIndex:
        if (Get.isRegistered<InstallmentsController>()) {
          Get.find<InstallmentsController>().loadPlans();
        }
        if (Get.isRegistered<RecurringBillsController>()) {
          Get.find<RecurringBillsController>().loadBills();
        }
        if (Get.isRegistered<ChequesController>()) {
          Get.find<ChequesController>().loadCheques();
        }
      case personsTabIndex:
        if (Get.isRegistered<PersonsController>()) {
          Get.find<PersonsController>().loadPersons();
        }
    }
  }
}
