import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

class ImageStorageService extends GetxService {
  static const String _receiptsDirName = 'receipts';

  Future<Directory> _ensureReceiptsDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${appDir.path}/$_receiptsDirName');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Compresses [sourcePath] to WebP, saves inside app documents directory,
  /// and returns the relative path (`receipts/<file>.webp`) for SQLite storage.
  Future<String?> saveCompressedReceipt(String sourcePath) async {
    final dir = await _ensureReceiptsDir();
    final fileName = 'receipt_${DateTime.now().millisecondsSinceEpoch}.webp';
    final targetPath = '${dir.path}/$fileName';

    final result = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      targetPath,
      format: CompressFormat.webp,
      quality: 80,
    );

    if (result == null) return null;
    return '$_receiptsDirName/$fileName';
  }

  Future<File?> resolveReceiptFile(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return null;
    final appDir = await getApplicationDocumentsDirectory();
    final file = File('${appDir.path}/$relativePath');
    if (!await file.exists()) return null;
    return file;
  }

  Future<void> deleteReceipt(String? relativePath) async {
    if (relativePath == null || relativePath.isEmpty) return;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final file = File('${appDir.path}/$relativePath');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors on missing/inaccessible files.
    }
  }

  Future<int> cleanupOrphanReceipts(Set<String> referencedPaths) async {
    var deletedCount = 0;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final dir = Directory('${appDir.path}/$_receiptsDirName');
      if (!await dir.exists()) return 0;

      await for (final entity in dir.list()) {
        if (entity is File) {
          final fileName = entity.uri.pathSegments.isNotEmpty
              ? entity.uri.pathSegments.last
              : '';
          final relative = '$_receiptsDirName/$fileName';
          if (!referencedPaths.contains(relative)) {
            await entity.delete();
            deletedCount++;
          }
        }
      }
    } catch (_) {
      // Ignore filesystem errors during cleanup.
    }
    return deletedCount;
  }
}
