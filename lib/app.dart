import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/app_strings.dart';
import 'package:paapp/core/di/initial_binding.dart';
import 'package:paapp/core/routes/app_pages.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

class PaappApp extends GetView<ThemeService> {
  const PaappApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isDark = controller.isDarkMode.value;
      return GetMaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        locale: const Locale('fa', 'IR'),
        fallbackLocale: const Locale('fa', 'IR'),
        supportedLocales: const [Locale('fa', 'IR')],
        localizationsDelegates: const [
          PersianMaterialLocalizations.delegate,
          PersianCupertinoLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        theme: isDark ? AppTheme.dark : AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        initialBinding: InitialBinding(),
        initialRoute: AppRoutes.dashboard,
        getPages: AppPages.routes,
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          );
        },
      );
    });
  }
}
