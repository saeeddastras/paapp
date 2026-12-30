import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/db_constants.dart';
import 'package:paapp/core/database/app_database.dart';
import 'package:paapp/core/database/app_database_factory.dart';
import 'package:paapp/core/di/initial_binding.dart';
import 'package:paapp/core/errors/failures.dart';
import 'package:paapp/core/result/result.dart';
import 'package:paapp/core/routes/app_routes.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class BackupStatusInfo {
  final bool enabled;
  final int hour;
  final int minute;
  final int maxRetained;
  final int lastBackupEpoch;
  final String? lastBackupName;
  final int lastBackupSizeBytes;
  final String? lastBackupUri;
  final String lastBackupLocation;
  final String? lastBackupTrigger;
  final String? lastBackupError;
  final int nextAlarmEpoch;
  final int backupCount;
  final bool exactAlarmsAllowed;
  final bool ignoringBatteryOptimizations;
  final String locationLabel;

  const BackupStatusInfo({
    this.enabled = true,
    this.hour = 23,
    this.minute = 30,
    this.maxRetained = 14,
    this.lastBackupEpoch = 0,
    this.lastBackupName,
    this.lastBackupSizeBytes = 0,
    this.lastBackupUri,
    this.lastBackupLocation = 'Download/PAAPP_Backups',
    this.lastBackupTrigger,
    this.lastBackupError,
    this.nextAlarmEpoch = 0,
    this.backupCount = 0,
    this.exactAlarmsAllowed = true,
    this.ignoringBatteryOptimizations = true,
    this.locationLabel = 'Download/PAAPP_Backups',
  });

  bool get hasLastBackup => lastBackupEpoch > 0 && lastBackupName != null;
  bool get hasError => lastBackupError != null && lastBackupError!.isNotEmpty;

  factory BackupStatusInfo.fromMap(
    Map<dynamic, dynamic> map, {
    bool ignoringBatteryOptimizations = true,
  }) {
    return BackupStatusInfo(
      enabled: (map['enabled'] as bool?) ?? true,
      hour: (map['hour'] as num?)?.toInt() ?? 23,
      minute: (map['minute'] as num?)?.toInt() ?? 30,
      maxRetained: (map['maxRetained'] as num?)?.toInt() ?? 14,
      lastBackupEpoch: (map['lastBackupEpoch'] as num?)?.toInt() ?? 0,
      lastBackupName: map['lastBackupName'] as String?,
      lastBackupSizeBytes: (map['lastBackupSizeBytes'] as num?)?.toInt() ?? 0,
      lastBackupUri: map['lastBackupUri'] as String?,
      lastBackupLocation:
          (map['lastBackupLocation'] as String?) ?? 'Download/PAAPP_Backups',
      lastBackupTrigger: map['lastBackupTrigger'] as String?,
      lastBackupError: map['lastBackupError'] as String?,
      nextAlarmEpoch: (map['nextAlarmEpoch'] as num?)?.toInt() ?? 0,
      backupCount: (map['backupCount'] as num?)?.toInt() ?? 0,
      exactAlarmsAllowed: (map['exactAlarmsAllowed'] as bool?) ?? true,
      ignoringBatteryOptimizations: ignoringBatteryOptimizations,
      locationLabel:
          (map['locationLabel'] as String?) ?? 'Download/PAAPP_Backups',
    );
  }
}

class BackupFileEntry {
  final String fileName;
  final String uri;
  final int sizeBytes;
  final int createdAtEpoch;
  final String locationLabel;

  const BackupFileEntry({
    required this.fileName,
    required this.uri,
    required this.sizeBytes,
    required this.createdAtEpoch,
    required this.locationLabel,
  });

  factory BackupFileEntry.fromMap(Map<dynamic, dynamic> map) {
    return BackupFileEntry(
      fileName: (map['fileName'] as String?) ?? 'paapp_backup.zip',
      uri: (map['uri'] as String?) ?? '',
      sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
      createdAtEpoch: (map['createdAtEpoch'] as num?)?.toInt() ?? 0,
      locationLabel:
          (map['locationLabel'] as String?) ?? 'Download/PAAPP_Backups',
    );
  }
}

class PickedBackupFile {
  final File file;
  final String fileName;

  const PickedBackupFile({required this.file, required this.fileName});
}

class BackupValidationInfo {
  final int dbEntrySizeBytes;
  final int receiptsCount;
  final int? createdAtEpoch;

  const BackupValidationInfo({
    required this.dbEntrySizeBytes,
    required this.receiptsCount,
    this.createdAtEpoch,
  });
}

class BackupService extends GetxService {
  static const MethodChannel _channel = MethodChannel('com.sdco.app.paapp/backup');
  static const List<int> _sqliteMagic = [
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66,
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00,
  ];

  static const int defaultBackupHour = 23;
  static const int defaultBackupMinute = 30;
  static const int defaultMaxRetained = 14;

  final Rx<BackupStatusInfo> status = const BackupStatusInfo().obs;
  final RxList<BackupFileEntry> backups = <BackupFileEntry>[].obs;
  final RxBool isWorking = false.obs;
  final RxBool isNativeSupported = false.obs;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get needsAttention =>
      isNativeSupported.value &&
      (!status.value.enabled ||
          status.value.hasError ||
          !status.value.exactAlarmsAllowed);

  Future<void> init() async {
    if (!_isAndroid) return;
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'ensureScheduled',
      );
      if (raw != null) {
        isNativeSupported.value = true;
        final batteryOk = await isIgnoringBatteryOptimizations();
        status.value = BackupStatusInfo.fromMap(
          raw,
          ignoringBatteryOptimizations: batteryOk,
        );
        await listBackups();
      }
    } on MissingPluginException {
      isNativeSupported.value = false;
    } on PlatformException {
      isNativeSupported.value = false;
    }
  }

  Future<BackupStatusInfo> refreshStatus() async {
    if (!_isAndroid) return status.value;
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'getBackupStatus',
      );
      if (raw != null) {
        isNativeSupported.value = true;
        final batteryOk = await isIgnoringBatteryOptimizations();
        status.value = BackupStatusInfo.fromMap(
          raw,
          ignoringBatteryOptimizations: batteryOk,
        );
      }
    } on MissingPluginException {
      isNativeSupported.value = false;
    } on PlatformException {
      // Keep previous cached status.
    }
    return status.value;
  }

  Future<Result<BackupStatusInfo>> setAutoBackupConfig({
    required bool enabled,
    int? hour,
    int? minute,
    int? maxRetained,
  }) async {
    if (!_isAndroid) {
      return const Err(
        ValidationFailure('پشتیبان‌گیری خودکار شبانه فقط در اندروید فعال است.'),
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'setAutoBackupConfig',
        <String, dynamic>{
          'enabled': enabled,
          'hour': hour ?? status.value.hour,
          'minute': minute ?? status.value.minute,
          'maxRetained': maxRetained ?? status.value.maxRetained,
        },
      );
      if (raw != null) {
        isNativeSupported.value = true;
        final batteryOk = await isIgnoringBatteryOptimizations();
        final info = BackupStatusInfo.fromMap(
          raw,
          ignoringBatteryOptimizations: batteryOk,
        );
        status.value = info;
        return Success(info);
      }
      return const Err(UnexpectedFailure('تغییر تنظیمات بکاپ ناموفق بود.'));
    } on MissingPluginException {
      return const Err(
        UnexpectedFailure('سرویس بکاپ در این دستگاه در دسترس نیست.'),
      );
    } on PlatformException catch (e) {
      return Err(UnexpectedFailure(e.message ?? 'خطا در ذخیره تنظیمات بکاپ.'));
    }
  }

  Future<void> _checkpointDatabase() async {
    if (!Get.isRegistered<AppDatabase>()) return;
    try {
      await Get.find<AppDatabase>().database.execute(
            'PRAGMA wal_checkpoint(FULL);',
          );
    } catch (_) {
      // Ignore checkpoint error if DB is busy or not in WAL mode.
    }
  }

  Future<Result<BackupFileEntry>> runBackupNow() async {
    if (isWorking.value) {
      return const Err(ValidationFailure('عملیات بکاپ در حال انجام است.'));
    }
    isWorking.value = true;
    try {
      await _checkpointDatabase();
      if (_isAndroid) {
        final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
          'runBackupNow',
        );
        if (raw == null) {
          return const Err(UnexpectedFailure('پاسخی از سرویس بکاپ دریافت نشد.'));
        }
        final ok = (raw['success'] as bool?) ?? false;
        if (!ok) {
          final msg = (raw['errorMessage'] as String?) ??
              'خطا در تهیه نسخه پشتیبان.';
          await refreshStatus();
          return Err(UnexpectedFailure(msg));
        }
        final entry = BackupFileEntry.fromMap(raw);
        await refreshStatus();
        await listBackups();
        return Success(entry);
      }

      final file = await exportBackupZip();
      final stat = await file.stat();
      return Success(
        BackupFileEntry(
          fileName: file.uri.pathSegments.last,
          uri: file.uri.toString(),
          sizeBytes: stat.size,
          createdAtEpoch: stat.modified.millisecondsSinceEpoch,
          locationLabel: file.parent.path,
        ),
      );
    } on MissingPluginException {
      return const Err(
        UnexpectedFailure('سرویس بکاپ بومی در دسترس نیست.'),
      );
    } on PlatformException catch (e) {
      return Err(UnexpectedFailure(e.message ?? 'خطا در تهیه نسخه پشتیبان.'));
    } catch (e) {
      return Err(UnexpectedFailure(e.toString()));
    } finally {
      isWorking.value = false;
    }
  }

  Future<List<BackupFileEntry>> listBackups() async {
    if (!_isAndroid) return const [];
    try {
      final rawList = await _channel.invokeListMethod<dynamic>('listBackups');
      final entries = (rawList ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .map(BackupFileEntry.fromMap)
          .toList();
      backups.assignAll(entries);
      return entries;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  Future<bool> deleteBackup(BackupFileEntry entry) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'deleteBackup',
        <String, dynamic>{'uri': entry.uri},
      );
      if (ok == true) {
        await listBackups();
        await refreshStatus();
      }
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<File?> prepareShareFile(BackupFileEntry entry) async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'copyBackupToCache',
        <String, dynamic>{
          'uri': entry.uri,
          'fileName': entry.fileName,
        },
      );
      final path = raw?['path'] as String?;
      if (path == null || path.isEmpty) return null;
      final file = File(path);
      return await file.exists() ? file : null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<PickedBackupFile?> pickBackupFileForRestore() async {
    if (!_isAndroid) return null;
    try {
      final raw = await _channel.invokeMapMethod<dynamic, dynamic>(
        'pickBackupFile',
      );
      if (raw == null) return null;
      final path = raw['path'] as String?;
      final name = (raw['fileName'] as String?) ?? 'paapp_backup.zip';
      if (path == null || path.isEmpty) return null;
      final file = File(path);
      if (!await file.exists()) return null;
      return PickedBackupFile(file: file, fileName: name);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> isIgnoringBatteryOptimizations() async {
    if (!_isAndroid) return true;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'isIgnoringBatteryOptimizations',
      );
      return ok ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return true;
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('openBatteryOptimizationSettings');
    } catch (_) {}
  }

  Future<void> openExactAlarmSettings() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('openExactAlarmSettings');
    } catch (_) {}
  }

  /// Validates that [zipFile] contains a valid SQLite database file matching
  /// [DbConstants.databaseName] without modifying local storage.
  Future<Result<BackupValidationInfo>> validateBackupZip(File zipFile) async {
    try {
      if (!await zipFile.exists()) {
        return const Err(ValidationFailure('فایل پشتیبان پیدا نشد.'));
      }
      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      ArchiveFile? dbEntry;
      ArchiveFile? metaEntry;
      var receiptsCount = 0;

      for (final file in archive.files) {
        if (!file.isFile) continue;
        final normalized = file.name.replaceAll('\\', '/');
        if (_isUnsafeZipPath(normalized)) {
          return const Err(ValidationFailure('مسیر نامعتبر داخل فایل بکاپ.'));
        }
        final baseName = normalized.split('/').last;
        if (baseName == DbConstants.databaseName) {
          dbEntry = file;
        } else if (baseName == 'backup_meta.json') {
          metaEntry = file;
        } else if (normalized.startsWith('receipts/')) {
          receiptsCount++;
        }
      }

      if (dbEntry == null) {
        return const Err(
          ValidationFailure('فایل دیتابیس داخل این بکاپ پیدا نشد.'),
        );
      }

      final dbBytes = dbEntry.content as List<int>;
      if (!_hasValidSqliteHeader(dbBytes)) {
        return const Err(
          ValidationFailure('فایل دیتابیس داخل بکاپ معتبر نیست یا آسیب دیده است.'),
        );
      }

      int? createdAtEpoch;
      if (metaEntry != null) {
        try {
          final jsonStr = utf8.decode(metaEntry.content as List<int>);
          final decoded = json.decode(jsonStr);
          if (decoded is Map<String, dynamic>) {
            createdAtEpoch = (decoded['createdAtEpoch'] as num?)?.toInt();
          }
        } catch (_) {}
      }

      return Success(
        BackupValidationInfo(
          dbEntrySizeBytes: dbBytes.length,
          receiptsCount: receiptsCount,
          createdAtEpoch: createdAtEpoch,
        ),
      );
    } catch (_) {
      return const Err(
        ValidationFailure('فایل انتخاب‌شده یک آرشیو ZIP معتبر نیست.'),
      );
    }
  }

  /// Restores database and receipts atomically from [zipFile], then reopens
  /// [AppDatabase] and refreshes app navigation so all controllers reload data.
  Future<Result<BackupValidationInfo>> restoreFromZipFile(
    File zipFile, {
    bool reopenAndNavigate = true,
  }) async {
    if (isWorking.value) {
      return const Err(ValidationFailure('عملیات دیگری در حال انجام است.'));
    }
    isWorking.value = true;
    try {
      final validation = await validateBackupZip(zipFile);
      final BackupValidationInfo info;
      switch (validation) {
        case Success(:final data):
          info = data;
        case Err(:final failure):
          return Err(failure);
      }

      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      final dbFolder = await getDatabasesPath();
      final dbDir = Directory(dbFolder);
      if (!await dbDir.exists()) {
        await dbDir.create(recursive: true);
      }
      final dbPath = '$dbFolder/${DbConstants.databaseName}';
      final appDir = await getApplicationDocumentsDirectory();
      final receiptsDir = Directory('${appDir.path}/receipts');

      if (reopenAndNavigate && Get.isRegistered<AppDatabase>()) {
        try {
          await Get.find<AppDatabase>().close();
        } catch (_) {}
      }

      for (final suffix in const ['-wal', '-shm', '-journal']) {
        final sidecar = File('$dbPath$suffix');
        if (await sidecar.exists()) {
          await sidecar.delete();
        }
      }

      if (await receiptsDir.exists()) {
        await receiptsDir.delete(recursive: true);
      }

      for (final entry in archive.files) {
        if (!entry.isFile) continue;
        final normalized = entry.name.replaceAll('\\', '/');
        if (_isUnsafeZipPath(normalized)) continue;
        final baseName = normalized.split('/').last;
        final content = entry.content as List<int>;

        if (baseName == DbConstants.databaseName) {
          await File(dbPath).writeAsBytes(content, flush: true);
        } else if (baseName == '${DbConstants.databaseName}-wal') {
          await File('$dbPath-wal').writeAsBytes(content, flush: true);
        } else if (baseName == '${DbConstants.databaseName}-shm') {
          await File('$dbPath-shm').writeAsBytes(content, flush: true);
        } else if (normalized.startsWith('receipts/')) {
          final rel = normalized.substring('receipts/'.length);
          if (rel.isEmpty || _isUnsafeZipPath(rel)) continue;
          final target = File('${receiptsDir.path}/$rel');
          await target.parent.create(recursive: true);
          await target.writeAsBytes(content, flush: true);
        }
      }

      if (reopenAndNavigate) {
        final newDb = await AppDatabaseFactory.open();
        if (Get.isRegistered<AppDatabase>()) {
          await Get.delete<AppDatabase>(force: true);
        }
        Get.put<AppDatabase>(newDb, permanent: true);
        InitialBinding.registerDatabaseDependencies();
        Get.offAllNamed(AppRoutes.dashboard);
      }

      return Success(info);
    } catch (e) {
      return Err(UnexpectedFailure('خطا در بازیابی بکاپ: $e'));
    } finally {
      isWorking.value = false;
    }
  }

  /// Creates an ad-hoc ZIP archive in the app cache directory (useful for
  /// sharing or desktop/non-Android fallback).
  Future<File> exportBackupZip() async {
    await _checkpointDatabase();
    final dbFolder = await getDatabasesPath();
    final dbFile = File('$dbFolder/${DbConstants.databaseName}');
    final appDir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory('${appDir.path}/receipts');

    final tempDir = await getTemporaryDirectory();
    final zipPath =
        '${tempDir.path}/paapp_backup_${DateTime.now().millisecondsSinceEpoch}.zip';

    final encoder = ZipFileEncoder();
    encoder.create(zipPath);
    if (await dbFile.exists()) {
      await encoder.addFile(dbFile);
    }
    final walFile = File('${dbFile.path}-wal');
    if (await walFile.exists() && await walFile.length() > 0) {
      await encoder.addFile(walFile);
    }
    final shmFile = File('${dbFile.path}-shm');
    if (await shmFile.exists() && await shmFile.length() > 0) {
      await encoder.addFile(shmFile);
    }
    var receiptsCount = 0;
    if (await receiptsDir.exists()) {
      await for (final entity in receiptsDir.list(recursive: true)) {
        if (entity is File) receiptsCount++;
      }
      await encoder.addDirectory(receiptsDir);
    }
    final metaFile = File('${tempDir.path}/backup_meta.json');
    await metaFile.writeAsString(
      json.encode({
        'app': 'PAAPP',
        'createdAtEpoch': DateTime.now().millisecondsSinceEpoch,
        'trigger': 'manual',
        'databaseName': DbConstants.databaseName,
        'receiptsCount': receiptsCount,
      }),
    );
    await encoder.addFile(metaFile);
    await encoder.close();
    try {
      await metaFile.delete();
    } catch (_) {}

    return File(zipPath);
  }

  static bool _isUnsafeZipPath(String path) {
    if (path.isEmpty || path.startsWith('/') || path.contains(':')) return true;
    final segments = path.split('/');
    return segments.any((s) => s == '..');
  }

  static bool _hasValidSqliteHeader(List<int> bytes) {
    if (bytes.length < _sqliteMagic.length) return false;
    for (var i = 0; i < _sqliteMagic.length; i++) {
      if (bytes[i] != _sqliteMagic[i]) return false;
    }
    return true;
  }

  static String formatSize(int bytes) {
    if (bytes <= 0) return '۰ بایت';
    if (bytes < 1024) return '$bytes بایت';
    final kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(0)} کیلوبایت';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} مگابایت';
  }
}
