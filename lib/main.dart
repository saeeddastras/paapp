import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/app.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/database/app_database_factory.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppTheme.init();
  Get.put<ThemeService>(ThemeService(), permanent: true);

  final database = await AppDatabaseFactory.open();
  Get.put<AppDatabase>(database, permanent: true);

  runApp(const PaappApp());
}
