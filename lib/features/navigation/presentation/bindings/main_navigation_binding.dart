import 'package:get/get.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/features/accounts/presentation/bindings/accounts_binding.dart';
import 'package:paapp/features/dashboard/presentation/bindings/dashboard_binding.dart';
import 'package:paapp/features/installments/presentation/bindings/installments_binding.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:paapp/features/persons/presentation/bindings/persons_binding.dart';

class MainNavigationBinding extends Bindings {
  @override
  void dependencies() {
    if (Get.isRegistered<AppDatabase>()) {
      DashboardBinding().dependencies();
      AccountsBinding().dependencies();
      InstallmentsBinding().dependencies();
      PersonsBinding().dependencies();
    }

    if (!Get.isRegistered<MainNavigationController>()) {
      Get.lazyPut(() => MainNavigationController());
    }
  }
}
