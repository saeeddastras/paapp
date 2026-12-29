import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:paapp/app.dart';
import 'package:paapp/core/constants/db_constants.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/database/database_migrations.dart';
import 'package:paapp/core/services/theme_service.dart';
import 'package:paapp/core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppTheme.init();
  Get.put<ThemeService>(ThemeService(), permanent: true);

  final database = await $FloorAppDatabase
      .databaseBuilder(DbConstants.databaseName)
      .addMigrations([
        DatabaseMigrations.migration1To2,
        DatabaseMigrations.migration2To3,
        DatabaseMigrations.migration3To4,
        DatabaseMigrations.migration4To5,
        DatabaseMigrations.migration5To6,
        DatabaseMigrations.migration6To7,
        DatabaseMigrations.migration7To8,
        DatabaseMigrations.migration8To9,
        DatabaseMigrations.migration9To10,
        DatabaseMigrations.migration10To11,
      ])
      .build();
  Get.put<AppDatabase>(database, permanent: true);

  runApp(const PaappApp());
}
