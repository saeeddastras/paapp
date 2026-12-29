import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:get/get.dart';
import 'package:paapp/core/constants/db_constants.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class BackupService extends GetxService {
  Future<File> exportBackupZip() async {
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
    if (await receiptsDir.exists()) {
      await encoder.addDirectory(receiptsDir);
    }
    await encoder.close();

    return File(zipPath);
  }
}
