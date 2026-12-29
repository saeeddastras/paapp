import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ui_kit/theme/ui_color.dart';
import 'package:ui_kit/ui_theme.dart';
import 'package:ui_kit/uikit.dart';

class ThemeService extends GetxService with WidgetsBindingObserver {
  final RxBool isDarkMode = UiKit.instance.isDarkMode.obs;
  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangePlatformBrightness() {
    if (themeMode.value == ThemeMode.system) {
      final platformDark =
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark;
      _applyDarkMode(platformDark);
    }
  }

  void setThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    final bool dark;
    switch (mode) {
      case ThemeMode.light:
        dark = false;
      case ThemeMode.dark:
        dark = true;
      case ThemeMode.system:
        dark =
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark;
    }
    _applyDarkMode(dark);
  }

  void toggleTheme() {
    setThemeMode(isDarkMode.value ? ThemeMode.light : ThemeMode.dark);
  }

  void _applyDarkMode(bool dark) {
    if (isDarkMode.value == dark && UiColor.darkMode == dark) return;
    UiTheme.setDarkMode(dark);
    isDarkMode.value = dark;
  }
}
