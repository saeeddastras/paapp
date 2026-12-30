import 'package:paapp/core/constants/db_constants.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/database/database_migrations.dart';

abstract final class AppDatabaseFactory {
  static Future<AppDatabase> open({String? name}) {
    return $FloorAppDatabase
        .databaseBuilder(name ?? DbConstants.databaseName)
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
          DatabaseMigrations.migration11To12,
        ])
        .build();
  }
}
