package com.sdco.app.paapp.backup

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.sdco.app.paapp.R
import org.json.JSONObject
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.OutputStream
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream

data class BackupResult(
    val success: Boolean,
    val fileName: String? = null,
    val uriString: String? = null,
    val sizeBytes: Long = 0L,
    val locationLabel: String = BackupManager.PUBLIC_RELATIVE_PATH,
    val createdAtEpoch: Long = 0L,
    val errorMessage: String? = null,
)

data class BackupEntry(
    val fileName: String,
    val uriString: String,
    val sizeBytes: Long,
    val createdAtEpoch: Long,
    val locationLabel: String,
)

object BackupManager {
    const val DATABASE_NAME = "paapp_finance.db"
    const val BACKUP_DIR_NAME = "PAAPP_Backups"
    const val PUBLIC_RELATIVE_PATH = "Download/PAAPP_Backups"
    const val BACKUP_FILE_PREFIX = "paapp_backup_"
    const val BACKUP_FILE_EXT = ".zip"

    const val PREFS_NAME = "paapp_backup_prefs"
    const val KEY_AUTO_ENABLED = "auto_backup_enabled"
    const val KEY_HOUR = "backup_hour"
    const val KEY_MINUTE = "backup_minute"
    const val KEY_MAX_RETAINED = "max_retained"
    const val KEY_LAST_EPOCH = "last_backup_epoch"
    const val KEY_LAST_NAME = "last_backup_name"
    const val KEY_LAST_SIZE = "last_backup_size"
    const val KEY_LAST_URI = "last_backup_uri"
    const val KEY_LAST_LOCATION = "last_backup_location"
    const val KEY_LAST_TRIGGER = "last_backup_trigger"
    const val KEY_LAST_ERROR = "last_backup_error"
    const val KEY_NEXT_ALARM_EPOCH = "next_alarm_epoch"

    const val DEFAULT_HOUR = 23
    const val DEFAULT_MINUTE = 30
    const val DEFAULT_MAX_RETAINED = 14

    private const val ALARM_REQUEST_CODE = 23301
    private const val NOTIFICATION_CHANNEL_ID = "paapp_daily_backup_channel"
    private const val NOTIFICATION_ID = 23302
    private const val ACTION_DAILY_BACKUP = "com.sdco.app.paapp.ACTION_DAILY_BACKUP"

    private val SQLITE_MAGIC = "SQLite format 3\u0000".toByteArray(Charsets.US_ASCII)

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isAutoBackupEnabled(context: Context): Boolean =
        prefs(context).getBoolean(KEY_AUTO_ENABLED, true)

    fun getBackupHour(context: Context): Int =
        prefs(context).getInt(KEY_HOUR, DEFAULT_HOUR).coerceIn(0, 23)

    fun getBackupMinute(context: Context): Int =
        prefs(context).getInt(KEY_MINUTE, DEFAULT_MINUTE).coerceIn(0, 59)

    fun getMaxRetained(context: Context): Int =
        prefs(context).getInt(KEY_MAX_RETAINED, DEFAULT_MAX_RETAINED).coerceIn(3, 60)

    fun setConfig(
        context: Context,
        enabled: Boolean,
        hour: Int,
        minute: Int,
        maxRetained: Int,
    ) {
        prefs(context).edit()
            .putBoolean(KEY_AUTO_ENABLED, enabled)
            .putInt(KEY_HOUR, hour.coerceIn(0, 23))
            .putInt(KEY_MINUTE, minute.coerceIn(0, 59))
            .putInt(KEY_MAX_RETAINED, maxRetained.coerceIn(3, 60))
            .apply()
        if (enabled) {
            scheduleNextDailyBackup(context)
        } else {
            cancelScheduledBackup(context)
        }
    }

    fun getStatusMap(context: Context): Map<String, Any?> {
        val p = prefs(context)
        val entries = listBackups(context)
        val exactAllowed = canScheduleExactAlarms(context)
        return mapOf(
            "enabled" to p.getBoolean(KEY_AUTO_ENABLED, true),
            "hour" to p.getInt(KEY_HOUR, DEFAULT_HOUR),
            "minute" to p.getInt(KEY_MINUTE, DEFAULT_MINUTE),
            "maxRetained" to p.getInt(KEY_MAX_RETAINED, DEFAULT_MAX_RETAINED),
            "lastBackupEpoch" to p.getLong(KEY_LAST_EPOCH, 0L),
            "lastBackupName" to p.getString(KEY_LAST_NAME, null),
            "lastBackupSizeBytes" to p.getLong(KEY_LAST_SIZE, 0L),
            "lastBackupUri" to p.getString(KEY_LAST_URI, null),
            "lastBackupLocation" to (p.getString(KEY_LAST_LOCATION, null) ?: PUBLIC_RELATIVE_PATH),
            "lastBackupTrigger" to p.getString(KEY_LAST_TRIGGER, null),
            "lastBackupError" to p.getString(KEY_LAST_ERROR, null),
            "nextAlarmEpoch" to p.getLong(KEY_NEXT_ALARM_EPOCH, 0L),
            "backupCount" to entries.size,
            "exactAlarmsAllowed" to exactAllowed,
            "locationLabel" to resolvePreferredLocationLabel(context),
        )
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return alarmManager.canScheduleExactAlarms()
    }

    private fun buildAlarmPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, DailyBackupReceiver::class.java).apply {
            action = ACTION_DAILY_BACKUP
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, ALARM_REQUEST_CODE, intent, flags)
    }

    fun scheduleNextDailyBackup(context: Context): Long {
        val appContext = context.applicationContext
        if (!isAutoBackupEnabled(appContext)) {
            cancelScheduledBackup(appContext)
            return 0L
        }

        val hour = getBackupHour(appContext)
        val minute = getBackupMinute(appContext)
        val now = Calendar.getInstance()
        val next = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (!after(now)) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }

        val triggerAtMillis = next.timeInMillis
        val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = buildAlarmPendingIntent(appContext)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent,
                    )
                } else {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent,
                    )
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent,
            )
        }

        prefs(appContext).edit().putLong(KEY_NEXT_ALARM_EPOCH, triggerAtMillis).apply()
        return triggerAtMillis
    }

    fun cancelScheduledBackup(context: Context) {
        val appContext = context.applicationContext
        val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(buildAlarmPendingIntent(appContext))
        prefs(appContext).edit().putLong(KEY_NEXT_ALARM_EPOCH, 0L).apply()
    }

    private fun resolvePreferredLocationLabel(context: Context): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return PUBLIC_RELATIVE_PATH
        }
        val hasWrite = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.WRITE_EXTERNAL_STORAGE,
        ) == PackageManager.PERMISSION_GRANTED
        return if (hasWrite) PUBLIC_RELATIVE_PATH else "Android/data/${context.packageName}/files/backups"
    }

    private fun findDatabaseFile(context: Context): File? {
        val standard = context.getDatabasePath(DATABASE_NAME)
        if (standard.exists() && standard.length() >= SQLITE_MAGIC.size) return standard
        val alt = File(context.applicationInfo.dataDir, "databases/$DATABASE_NAME")
        if (alt.exists() && alt.length() >= SQLITE_MAGIC.size) return alt
        return null
    }

    private fun findReceiptsDir(context: Context): File? {
        val flutterDir = File(context.applicationInfo.dataDir, "app_flutter/receipts")
        if (flutterDir.exists() && flutterDir.isDirectory) return flutterDir
        val filesDir = File(context.filesDir, "receipts")
        if (filesDir.exists() && filesDir.isDirectory) return filesDir
        return null
    }

    private fun hasValidSqliteHeader(file: File): Boolean {
        if (!file.exists() || file.length() < SQLITE_MAGIC.size) return false
        return try {
            FileInputStream(file).use { input ->
                val header = ByteArray(SQLITE_MAGIC.size)
                val read = input.read(header)
                read == SQLITE_MAGIC.size && header.contentEquals(SQLITE_MAGIC)
            }
        } catch (_: Exception) {
            false
        }
    }

    fun performBackup(context: Context, trigger: String): BackupResult {
        val appContext = context.applicationContext
        val nowEpoch = System.currentTimeMillis()
        var tempZip: File? = null

        return try {
            val dbFile = findDatabaseFile(appContext)
                ?: return recordFailure(appContext, trigger, "فایل دیتابیس پیدا نشد.")

            if (!hasValidSqliteHeader(dbFile)) {
                return recordFailure(appContext, trigger, "فایل دیتابیس معتبر نیست.")
            }

            val stamp = SimpleDateFormat("yyyy-MM-dd_HH-mm-ss", Locale.US).format(Date(nowEpoch))
            val fileName = "$BACKUP_FILE_PREFIX$stamp$BACKUP_FILE_EXT"
            tempZip = File(appContext.cacheDir, fileName)

            val receiptsDir = findReceiptsDir(appContext)
            var receiptsCount = 0

            ZipOutputStream(BufferedOutputStream(FileOutputStream(tempZip))).use { zos ->
                addFileToZip(zos, dbFile, DATABASE_NAME)

                val walFile = File("${dbFile.path}-wal")
                if (walFile.exists() && walFile.length() > 0L) {
                    addFileToZip(zos, walFile, "$DATABASE_NAME-wal")
                }
                val shmFile = File("${dbFile.path}-shm")
                if (shmFile.exists() && shmFile.length() > 0L) {
                    addFileToZip(zos, shmFile, "$DATABASE_NAME-shm")
                }

                if (receiptsDir != null) {
                    val files = receiptsDir.walkTopDown().filter { it.isFile }.toList()
                    for (file in files) {
                        val rel = file.relativeTo(receiptsDir).path.replace(File.separatorChar, '/')
                        addFileToZip(zos, file, "receipts/$rel")
                        receiptsCount++
                    }
                }

                val meta = JSONObject().apply {
                    put("app", "PAAPP")
                    put("createdAtEpoch", nowEpoch)
                    put("trigger", trigger)
                    put("databaseName", DATABASE_NAME)
                    put("databaseSizeBytes", dbFile.length())
                    put("receiptsCount", receiptsCount)
                    put("androidSdk", Build.VERSION.SDK_INT)
                }.toString()

                val metaBytes = meta.toByteArray(Charsets.UTF_8)
                val metaEntry = ZipEntry("backup_meta.json")
                zos.putNextEntry(metaEntry)
                zos.write(metaBytes)
                zos.closeEntry()
            }

            val saved = saveZipToPersistentLocation(appContext, tempZip, fileName)
            val maxRetained = getMaxRetained(appContext)
            pruneOldBackups(appContext, maxRetained)

            prefs(appContext).edit()
                .putLong(KEY_LAST_EPOCH, nowEpoch)
                .putString(KEY_LAST_NAME, fileName)
                .putLong(KEY_LAST_SIZE, saved.sizeBytes)
                .putString(KEY_LAST_URI, saved.uriString)
                .putString(KEY_LAST_LOCATION, saved.locationLabel)
                .putString(KEY_LAST_TRIGGER, trigger)
                .remove(KEY_LAST_ERROR)
                .apply()

            if (trigger == "auto") {
                showBackupNotification(
                    appContext,
                    success = true,
                    fileName = fileName,
                    sizeBytes = saved.sizeBytes,
                    location = saved.locationLabel,
                    errorMessage = null,
                )
            }

            BackupResult(
                success = true,
                fileName = fileName,
                uriString = saved.uriString,
                sizeBytes = saved.sizeBytes,
                locationLabel = saved.locationLabel,
                createdAtEpoch = nowEpoch,
            )
        } catch (e: Exception) {
            val msg = e.message?.takeIf { it.isNotBlank() } ?: "خطا در ایجاد فایل پشتیبان"
            recordFailure(appContext, trigger, msg)
        } finally {
            try {
                tempZip?.delete()
            } catch (_: Exception) {
            }
        }
    }

    private fun recordFailure(context: Context, trigger: String, message: String): BackupResult {
        prefs(context).edit()
            .putString(KEY_LAST_ERROR, message)
            .putString(KEY_LAST_TRIGGER, trigger)
            .apply()
        if (trigger == "auto") {
            showBackupNotification(
                context,
                success = false,
                fileName = null,
                sizeBytes = 0L,
                location = resolvePreferredLocationLabel(context),
                errorMessage = message,
            )
        }
        return BackupResult(success = false, errorMessage = message)
    }

    private fun addFileToZip(zos: ZipOutputStream, file: File, entryName: String) {
        val entry = ZipEntry(entryName)
        zos.putNextEntry(entry)
        FileInputStream(file).use { input ->
            input.copyTo(zos, bufferSize = 8192)
        }
        zos.closeEntry()
    }

    private data class SavedFile(
        val uriString: String,
        val sizeBytes: Long,
        val locationLabel: String,
    )

    private fun saveZipToPersistentLocation(
        context: Context,
        sourceZip: File,
        fileName: String,
    ): SavedFile {
        val size = sourceZip.length()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, fileName)
                put(MediaStore.Downloads.MIME_TYPE, "application/zip")
                put(
                    MediaStore.Downloads.RELATIVE_PATH,
                    "${Environment.DIRECTORY_DOWNLOADS}/$BACKUP_DIR_NAME",
                )
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("امکان ایجاد فایل در پوشه Download وجود ندارد.")

            try {
                val out: OutputStream = resolver.openOutputStream(uri)
                    ?: throw IllegalStateException("امکان نوشتن فایل پشتیبان وجود ندارد.")
                out.use { output ->
                    FileInputStream(sourceZip).use { input ->
                        input.copyTo(output, bufferSize = 8192)
                    }
                }
                val doneValues = ContentValues().apply {
                    put(MediaStore.Downloads.IS_PENDING, 0)
                }
                resolver.update(uri, doneValues, null, null)
            } catch (e: Exception) {
                try {
                    resolver.delete(uri, null, null)
                } catch (_: Exception) {
                }
                throw e
            }
            return SavedFile(
                uriString = uri.toString(),
                sizeBytes = size,
                locationLabel = PUBLIC_RELATIVE_PATH,
            )
        }

        val hasWrite = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.WRITE_EXTERNAL_STORAGE,
        ) == PackageManager.PERMISSION_GRANTED
        val targetDir = if (hasWrite) {
            @Suppress("DEPRECATION")
            File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                BACKUP_DIR_NAME,
            )
        } else {
            File(context.getExternalFilesDir(null) ?: context.filesDir, "backups")
        }
        if (!targetDir.exists()) {
            targetDir.mkdirs()
        }
        val destFile = File(targetDir, fileName)
        FileInputStream(sourceZip).use { input ->
            FileOutputStream(destFile).use { output ->
                input.copyTo(output, bufferSize = 8192)
            }
        }
        val label = if (hasWrite) PUBLIC_RELATIVE_PATH else "Android/data/${context.packageName}/files/backups"
        return SavedFile(
            uriString = Uri.fromFile(destFile).toString(),
            sizeBytes = destFile.length(),
            locationLabel = label,
        )
    }

    fun listBackups(context: Context): List<BackupEntry> {
        val result = mutableListOf<BackupEntry>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = context.contentResolver
            val projection = arrayOf(
                MediaStore.Downloads._ID,
                MediaStore.Downloads.DISPLAY_NAME,
                MediaStore.Downloads.SIZE,
                MediaStore.Downloads.DATE_ADDED,
                MediaStore.Downloads.RELATIVE_PATH,
            )
            val selection =
                "${MediaStore.Downloads.RELATIVE_PATH} LIKE ? AND ${MediaStore.Downloads.DISPLAY_NAME} LIKE ?"
            val selectionArgs = arrayOf("%$BACKUP_DIR_NAME%", "$BACKUP_FILE_PREFIX%$BACKUP_FILE_EXT")
            val sortOrder = "${MediaStore.Downloads.DATE_ADDED} DESC"
            try {
                resolver.query(
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                    projection,
                    selection,
                    selectionArgs,
                    sortOrder,
                )?.use { cursor ->
                    val idIdx = cursor.getColumnIndex(MediaStore.Downloads._ID)
                    val nameIdx = cursor.getColumnIndex(MediaStore.Downloads.DISPLAY_NAME)
                    val sizeIdx = cursor.getColumnIndex(MediaStore.Downloads.SIZE)
                    val dateIdx = cursor.getColumnIndex(MediaStore.Downloads.DATE_ADDED)
                    while (cursor.moveToNext()) {
                        val id = if (idIdx >= 0) cursor.getLong(idIdx) else continue
                        val name = if (nameIdx >= 0) cursor.getString(nameIdx) else continue
                        val size = if (sizeIdx >= 0) cursor.getLong(sizeIdx) else 0L
                        val addedSec = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
                        val uri = ContentUris.withAppendedId(
                            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                            id,
                        )
                        result.add(
                            BackupEntry(
                                fileName = name,
                                uriString = uri.toString(),
                                sizeBytes = size,
                                createdAtEpoch = addedSec * 1000L,
                                locationLabel = PUBLIC_RELATIVE_PATH,
                            ),
                        )
                    }
                }
            } catch (_: Exception) {
            }
            return result
        }

        val dirs = mutableListOf<Pair<File, String>>()
        @Suppress("DEPRECATION")
        dirs.add(
            File(
                Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                BACKUP_DIR_NAME,
            ) to PUBLIC_RELATIVE_PATH,
        )
        dirs.add(
            File(context.getExternalFilesDir(null) ?: context.filesDir, "backups") to
                "Android/data/${context.packageName}/files/backups",
        )
        for ((dir, label) in dirs) {
            if (!dir.exists() || !dir.isDirectory) continue
            dir.listFiles()
                ?.filter {
                    it.isFile &&
                        it.name.startsWith(BACKUP_FILE_PREFIX) &&
                        it.name.endsWith(BACKUP_FILE_EXT)
                }
                ?.forEach { file ->
                    result.add(
                        BackupEntry(
                            fileName = file.name,
                            uriString = Uri.fromFile(file).toString(),
                            sizeBytes = file.length(),
                            createdAtEpoch = file.lastModified(),
                            locationLabel = label,
                        ),
                    )
                }
        }
        return result.sortedByDescending { it.createdAtEpoch }
    }

    private fun pruneOldBackups(context: Context, maxRetained: Int) {
        val entries = listBackups(context)
        if (entries.size <= maxRetained) return
        val toDelete = entries.drop(maxRetained)
        for (entry in toDelete) {
            deleteBackup(context, entry.uriString)
        }
    }

    fun deleteBackup(context: Context, uriString: String): Boolean {
        return try {
            val uri = Uri.parse(uriString)
            if (uri.scheme == "file") {
                val path = uri.path ?: return false
                File(path).delete()
            } else {
                context.contentResolver.delete(uri, null, null) > 0
            }
        } catch (_: Exception) {
            false
        }
    }

    fun copyUriToCacheFile(
        context: Context,
        uriString: String,
        preferredName: String? = null,
    ): File {
        val uri = Uri.parse(uriString)
        val rawName = preferredName ?: queryDisplayName(context, uri) ?: "paapp_backup.zip"
        val safeName = rawName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val destFile = File(context.cacheDir, "backup_tmp_$safeName")
        if (uri.scheme == "file") {
            val src = File(uri.path ?: throw IllegalArgumentException("Invalid file path"))
            FileInputStream(src).use { input ->
                FileOutputStream(destFile).use { output ->
                    input.copyTo(output, bufferSize = 8192)
                }
            }
        } else {
            val input = context.contentResolver.openInputStream(uri)
                ?: throw IllegalStateException("امکان خواندن فایل انتخاب‌شده وجود ندارد.")
            input.use { inStream ->
                FileOutputStream(destFile).use { output ->
                    inStream.copyTo(output, bufferSize = 8192)
                }
            }
        }
        return destFile
    }

    fun queryDisplayName(context: Context, uri: Uri): String? {
        if (uri.scheme == "file") return uri.lastPathSegment
        return try {
            context.contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) cursor.getString(idx) else null
                } else {
                    null
                }
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun ensureNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "پشتیبان‌گیری خودکار روزانه",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "اعلان بی‌صدای نتیجه پشتیبان‌گیری خودکار شبانه (ساعت ۲۳:۳۰)"
                setShowBadge(false)
            }
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun showBackupNotification(
        context: Context,
        success: Boolean,
        fileName: String?,
        sizeBytes: Long,
        location: String,
        errorMessage: String?,
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }
        ensureNotificationChannel(context)
        val sizeKb = (sizeBytes / 1024L).coerceAtLeast(1L)
        val sizeText = if (sizeKb >= 1024L) {
            String.format(Locale.US, "%.1f MB", sizeKb / 1024.0)
        } else {
            "$sizeKb KB"
        }

        val title = if (success) {
            "پشتیبان‌گیری روزانه انجام شد"
        } else {
            "خطا در پشتیبان‌گیری روزانه"
        }
        val body = if (success) {
            "فایل ${fileName ?: ""} ($sizeText) در $location ذخیره شد."
        } else {
            errorMessage ?: "تهیه نسخه پشتیبان ناموفق بود."
        }

        val notification = NotificationCompat.Builder(context, NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setAutoCancel(true)
            .build()

        try {
            NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
        }
    }
}
