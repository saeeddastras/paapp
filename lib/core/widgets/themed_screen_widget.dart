import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:ui_kit/widgets/ui_screen.dart';

/// Wraps [UiScreen] and rebuilds its subtree cleanly whenever [ThemeService]
/// switches between Light and Dark palettes without calling `performReassemble`.
class ThemedScreenWidget extends StatelessWidget {
  final WidgetBuilder builder;

  const ThemedScreenWidget({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (Get.isRegistered<ThemeService>()) {
        Get.find<ThemeService>().isDarkMode.value;
      }
      return UiScreen(child: builder(context));
    });
  }
}
