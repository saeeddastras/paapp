import 'package:get/get.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/features/accounts/presentation/bindings/account_detail_binding.dart';
import 'package:paapp/features/accounts/presentation/bindings/accounts_binding.dart';
import 'package:paapp/features/accounts/presentation/screens/account_detail_screen.dart';
import 'package:paapp/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:paapp/features/installments/presentation/bindings/add_installment_plan_binding.dart';
import 'package:paapp/features/installments/presentation/bindings/installments_binding.dart';
import 'package:paapp/features/installments/presentation/bindings/plan_detail_binding.dart';
import 'package:paapp/features/installments/presentation/screens/add_installment_plan_screen.dart';
import 'package:paapp/features/installments/presentation/screens/installments_screen.dart';
import 'package:paapp/features/installments/presentation/screens/plan_detail_screen.dart';
import 'package:paapp/features/navigation/presentation/bindings/main_navigation_binding.dart';
import 'package:paapp/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:paapp/features/persons/presentation/bindings/person_detail_binding.dart';
import 'package:paapp/features/persons/presentation/bindings/persons_binding.dart';
import 'package:paapp/features/persons/presentation/screens/person_detail_screen.dart';
import 'package:paapp/features/persons/presentation/screens/persons_screen.dart';
import 'package:paapp/features/recurring_bills/presentation/bindings/add_recurring_bill_binding.dart';
import 'package:paapp/features/recurring_bills/presentation/bindings/recurring_bill_detail_binding.dart';
import 'package:paapp/features/recurring_bills/presentation/screens/add_recurring_bill_screen.dart';
import 'package:paapp/features/recurring_bills/presentation/screens/recurring_bill_detail_screen.dart';
import 'package:paapp/features/sms_sync/presentation/bindings/sms_startup_sync_binding.dart';
import 'package:paapp/features/sms_sync/presentation/screens/sms_startup_sync_screen.dart';

abstract final class AppPages {
  static final List<GetPage<dynamic>> routes = [
    GetPage(
      name: AppRoutes.smsSync,
      page: () => const SmsStartupSyncScreen(),
      binding: SmsStartupSyncBinding(),
    ),
    GetPage(
      name: AppRoutes.dashboard,
      page: () => const MainNavigationScreen(),
      binding: MainNavigationBinding(),
    ),
    GetPage(
      name: AppRoutes.installments,
      page: () => const InstallmentsScreen(),
      binding: InstallmentsBinding(),
    ),
    GetPage(
      name: AppRoutes.addInstallmentPlan,
      page: () => const AddInstallmentPlanScreen(),
      binding: AddInstallmentPlanBinding(),
    ),
    GetPage(
      name: AppRoutes.installmentPlanDetail,
      page: () => const PlanDetailScreen(),
      binding: PlanDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.addRecurringBill,
      page: () => const AddRecurringBillScreen(),
      binding: AddRecurringBillBinding(),
    ),
    GetPage(
      name: AppRoutes.recurringBillDetail,
      page: () => const RecurringBillDetailScreen(),
      binding: RecurringBillDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.persons,
      page: () => const PersonsScreen(),
      binding: PersonsBinding(),
    ),
    GetPage(
      name: AppRoutes.personDetail,
      page: () => const PersonDetailScreen(),
      binding: PersonDetailBinding(),
    ),
    GetPage(
      name: AppRoutes.accounts,
      page: () => const AccountsScreen(),
      binding: AccountsBinding(),
    ),
    GetPage(
      name: AppRoutes.accountDetail,
      page: () => const AccountDetailScreen(),
      binding: AccountDetailBinding(),
    ),
  ];
}
