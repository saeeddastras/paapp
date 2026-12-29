import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/widgets/themed_screen_widget.dart';
import 'package:paapp/features/accounts/presentation/screens/accounts_screen.dart';
import 'package:paapp/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:paapp/features/installments/presentation/controllers/installments_controller.dart';
import 'package:paapp/features/installments/presentation/screens/installments_screen.dart';
import 'package:paapp/features/navigation/presentation/controllers/main_navigation_controller.dart';
import 'package:paapp/features/navigation/presentation/widgets/app_bottom_navigation_bar_widget.dart';
import 'package:paapp/features/persons/presentation/screens/persons_screen.dart';
import 'package:paapp/features/recurring_bills/presentation/controllers/recurring_bills_controller.dart';
import 'package:ui_kit/theme/ui_color.dart';

class MainNavigationScreen extends GetView<MainNavigationController> {
  const MainNavigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemedScreenWidget(
      builder: (context) => Obx(() {
        final tabIndex = controller.currentIndex.value;
        final overduePlans = Get.isRegistered<InstallmentsController>()
            ? Get.find<InstallmentsController>().overduePlansCount.value
            : 0;
        final overdueBills = Get.isRegistered<RecurringBillsController>()
            ? Get.find<RecurringBillsController>().overdueBillsCount.value
            : 0;

        return PopScope(
          canPop: tabIndex == MainNavigationController.dashboardTabIndex,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop &&
                tabIndex != MainNavigationController.dashboardTabIndex) {
              controller.goToDashboard();
            }
          },
          child: Scaffold(
            backgroundColor: BgColor.first,
            body: IndexedStack(
              index: tabIndex,
              children: const [
                DashboardScreen(isRootTab: true),
                AccountsScreen(isRootTab: true),
                InstallmentsScreen(isRootTab: true),
                PersonsScreen(isRootTab: true),
              ],
            ),
            bottomNavigationBar: AppBottomNavigationBarWidget(
              currentIndex: tabIndex,
              overdueInstallmentsBadge: overduePlans + overdueBills,
              onTap: controller.changeTab,
            ),
          ),
        );
      }),
    );
  }
}
