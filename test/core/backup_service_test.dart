import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paapp/core/constants/db_constants.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/services/backup_service.dart';

void main() {
  late Directory tempDir;
  late BackupService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('paapp_backup_test_');
    service = BackupService();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<File> writeZip(String name, List<ArchiveFile> files) async {
    final archive = Archive();
    for (final f in files) {
      archive.addFile(f);
    }
    final bytes = ZipEncoder().encode(archive);
    final file = File('${tempDir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  test('validateBackupZip accepts valid SQLite database backup with receipts', () async {
    final sqliteHeader = Uint8List.fromList([
      ...utf8.encode('SQLite format 3\u0000'),
      0, 1, 2, 3, 4, 5, 6, 7,
    ]);
    final meta = utf8.encode(json.encode({
      'app': 'PAAPP',
      'createdAtEpoch': 1700000000000,
      'receiptsCount': 2,
    }));
    final zipFile = await writeZip('valid.zip', [
      ArchiveFile(DbConstants.databaseName, sqliteHeader.length, sqliteHeader),
      ArchiveFile('receipts/a.webp', 3, [1, 2, 3]),
      ArchiveFile('receipts/b.webp', 3, [4, 5, 6]),
      ArchiveFile('backup_meta.json', meta.length, meta),
    ]);

    final res = await service.validateBackupZip(zipFile);
    expect(res, isA<Success<BackupValidationInfo>>());
    final info = (res as Success<BackupValidationInfo>).data;
    expect(info.receiptsCount, 2);
    expect(info.dbEntrySizeBytes, sqliteHeader.length);
    expect(info.createdAtEpoch, 1700000000000);
  });

  test('validateBackupZip rejects archive without database file', () async {
    final zipFile = await writeZip('no_db.zip', [
      ArchiveFile('receipts/a.webp', 3, [1, 2, 3]),
    ]);

    final res = await service.validateBackupZip(zipFile);
    expect(res, isA<Err<BackupValidationInfo>>());
  });

  test('validateBackupZip rejects database with invalid SQLite magic header', () async {
    final badBytes = utf8.encode('NOT_A_VALID_SQLITE_DB');
    final zipFile = await writeZip('bad_db.zip', [
      ArchiveFile(DbConstants.databaseName, badBytes.length, badBytes),
    ]);

    final res = await service.validateBackupZip(zipFile);
    expect(res, isA<Err<BackupValidationInfo>>());
  });

  test('validateBackupZip rejects zip-slip unsafe paths', () async {
    final sqliteHeader = utf8.encode('SQLite format 3\u0000padding');
    final zipFile = await writeZip('slip.zip', [
      ArchiveFile(DbConstants.databaseName, sqliteHeader.length, sqliteHeader),
      ArchiveFile('../evil.txt', 4, [1, 2, 3, 4]),
    ]);

    final res = await service.validateBackupZip(zipFile);
    expect(res, isA<Err<BackupValidationInfo>>());
  });

  test('BackupStatusInfo.fromMap parses defaults and native fields cleanly', () {
    final info = BackupStatusInfo.fromMap({
      'enabled': true,
      'hour': 23,
      'minute': 30,
      'maxRetained': 14,
      'lastBackupEpoch': 1700000000000,
      'lastBackupName': 'paapp_backup_2026-12-30_23-30-00.zip',
      'lastBackupSizeBytes': 2048,
      'exactAlarmsAllowed': false,
      'backupCount': 3,
      'locationLabel': 'Download/PAAPP_Backups',
    }, ignoringBatteryOptimizations: false);

    expect(info.enabled, isTrue);
    expect(info.hour, 23);
    expect(info.minute, 30);
    expect(info.hasLastBackup, isTrue);
    expect(info.exactAlarmsAllowed, isFalse);
    expect(info.ignoringBatteryOptimizations, isFalse);
    expect(info.backupCount, 3);
    expect(info.locationLabel, 'Download/PAAPP_Backups');
  });

  test('formatSize formats bytes, kilobytes, and megabytes cleanly', () {
    expect(BackupService.formatSize(0), '۰ بایت');
    expect(BackupService.formatSize(512), '512 بایت');
    expect(BackupService.formatSize(2048), '2 کیلوبایت');
    expect(BackupService.formatSize(2 * 1024 * 1024), '2.0 مگابایت');
  });
}
