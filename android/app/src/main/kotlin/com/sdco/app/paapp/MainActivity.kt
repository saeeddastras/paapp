package com.sdco.app.paapp

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.Cursor
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.sdco.app.paapp.alarm.NativeAlarmRecord
import com.sdco.app.paapp.alarm.NativeAlarmScheduler
import com.sdco.app.paapp.alarm.NativeAlarmService
import com.sdco.app.paapp.backup.BackupManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val SMS_CHANNEL = "com.sdco.app.paapp/sms_inbox"
        private const val BACKUP_CHANNEL = "com.sdco.app.paapp/backup"
        private const val ALARM_CHANNEL = "com.sdco.app.paapp/alarm"
        private const val REQUEST_CODE_READ_SMS = 4101
        private const val REQUEST_CODE_PICK_BACKUP = 4102
        private const val DEFAULT_BATCH_LIMIT = 100
        private const val MAX_BATCH_LIMIT = 500
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingBackupPickResult: MethodChannel.Result? = null
    private var supportsKeywordSqlFilter: Boolean = true
    private val backupExecutor = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SMS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasReadSmsPermission" -> {
                    result.success(hasReadSmsPermission())
                }

                "requestReadSmsPermission" -> {
                    handleRequestReadSmsPermission(result)
                }

                "countCandidateInboxMessages" -> {
                    val sinceEpoch =
                        call.argument<Number>("sinceEpoch")?.toLong() ?: 0L
                    handleCountCandidateInboxMessages(sinceEpoch, result)
                }

                "readCandidateInboxBatch" -> {
                    val sinceEpoch =
                        call.argument<Number>("sinceEpoch")?.toLong() ?: 0L
                    val offset = call.argument<Int>("offset") ?: 0
                    val limit =
                        (call.argument<Int>("limit") ?: DEFAULT_BATCH_LIMIT)
                            .coerceIn(1, MAX_BATCH_LIMIT)
                    handleReadCandidateInboxBatch(
                        sinceEpoch = sinceEpoch,
                        offset = offset.coerceAtLeast(0),
                        limit = limit,
                        result = result,
                    )
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            BACKUP_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getBackupStatus" -> {
                    result.success(BackupManager.getStatusMap(applicationContext))
                }

                "setAutoBackupConfig" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    val hour = call.argument<Int>("hour") ?: BackupManager.DEFAULT_HOUR
                    val minute = call.argument<Int>("minute") ?: BackupManager.DEFAULT_MINUTE
                    val maxRetained =
                        call.argument<Int>("maxRetained") ?: BackupManager.DEFAULT_MAX_RETAINED
                    BackupManager.setConfig(
                        applicationContext,
                        enabled = enabled,
                        hour = hour,
                        minute = minute,
                        maxRetained = maxRetained,
                    )
                    result.success(BackupManager.getStatusMap(applicationContext))
                }

                "ensureScheduled" -> {
                    if (BackupManager.isAutoBackupEnabled(applicationContext)) {
                        BackupManager.scheduleNextDailyBackup(applicationContext)
                    }
                    result.success(BackupManager.getStatusMap(applicationContext))
                }

                "runBackupNow" -> {
                    backupExecutor.execute {
                        val backupResult = BackupManager.performBackup(
                            applicationContext,
                            trigger = "manual",
                        )
                        runOnUiThread {
                            result.success(
                                mapOf(
                                    "success" to backupResult.success,
                                    "fileName" to backupResult.fileName,
                                    "uri" to backupResult.uriString,
                                    "sizeBytes" to backupResult.sizeBytes,
                                    "locationLabel" to backupResult.locationLabel,
                                    "createdAtEpoch" to backupResult.createdAtEpoch,
                                    "errorMessage" to backupResult.errorMessage,
                                ),
                            )
                        }
                    }
                }

                "listBackups" -> {
                    val entries = BackupManager.listBackups(applicationContext).map { entry ->
                        mapOf(
                            "fileName" to entry.fileName,
                            "uri" to entry.uriString,
                            "sizeBytes" to entry.sizeBytes,
                            "createdAtEpoch" to entry.createdAtEpoch,
                            "locationLabel" to entry.locationLabel,
                        )
                    }
                    result.success(entries)
                }

                "deleteBackup" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    result.success(
                        if (uri.isEmpty()) false
                        else BackupManager.deleteBackup(applicationContext, uri),
                    )
                }

                "copyBackupToCache" -> {
                    val uri = call.argument<String>("uri") ?: ""
                    val fileName = call.argument<String>("fileName")
                    if (uri.isEmpty()) {
                        result.error("INVALID_URI", "Backup URI is empty", null)
                        return@setMethodCallHandler
                    }
                    backupExecutor.execute {
                        try {
                            val file = BackupManager.copyUriToCacheFile(
                                applicationContext,
                                uriString = uri,
                                preferredName = fileName,
                            )
                            runOnUiThread {
                                result.success(
                                    mapOf(
                                        "path" to file.absolutePath,
                                        "fileName" to (fileName ?: file.name),
                                    ),
                                )
                            }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.error("COPY_FAILED", e.message, null)
                            }
                        }
                    }
                }

                "pickBackupFile" -> {
                    handlePickBackupFile(result)
                }

                "canScheduleExactAlarms" -> {
                    result.success(BackupManager.canScheduleExactAlarms(applicationContext))
                }

                "openExactAlarmSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        try {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }

                "isIgnoringBatteryOptimizations" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    } else {
                        result.success(true)
                    }
                }

                "openBatteryOptimizationSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        try {
                            val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }

                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ALARM_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleAlarm" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val title = call.argument<String>("title") ?: "یادآور حسابداری شخصی"
                    val body = call.argument<String>("body") ?: "موعد یادآوری ثبت‌شده فرا رسید."
                    val triggerAtEpoch =
                        call.argument<Number>("triggerAtEpoch")?.toLong() ?: 0L
                    val payload = call.argument<String>("payload")
                    val scope = call.argument<String>("scope") ?: "default"
                    if (id <= 0 || triggerAtEpoch <= 0L) {
                        result.success(false)
                    } else {
                        val ok = NativeAlarmScheduler.scheduleAlarm(
                            applicationContext,
                            NativeAlarmRecord(
                                id = id,
                                title = title,
                                body = body,
                                triggerAtEpoch = triggerAtEpoch,
                                payload = payload,
                                scope = scope,
                            ),
                        )
                        result.success(ok)
                    }
                }

                "replaceScopedAlarms" -> {
                    val scope = call.argument<String>("scope") ?: "default"
                    val rawList = call.argument<List<Map<String, Any?>>>("alarms") ?: emptyList()
                    val records = rawList.mapNotNull { item ->
                        val id = (item["id"] as? Number)?.toInt() ?: return@mapNotNull null
                        val trigger =
                            (item["triggerAtEpoch"] as? Number)?.toLong() ?: return@mapNotNull null
                        if (id <= 0 || trigger <= 0L) return@mapNotNull null
                        NativeAlarmRecord(
                            id = id,
                            title = (item["title"] as? String) ?: "یادآور حسابداری شخصی",
                            body = (item["body"] as? String) ?: "موعد یادآوری ثبت‌شده فرا رسید.",
                            triggerAtEpoch = trigger,
                            payload = item["payload"] as? String,
                            scope = scope,
                        )
                    }
                    val count = NativeAlarmScheduler.replaceScopedAlarms(
                        applicationContext,
                        scope = scope,
                        newRecords = records,
                    )
                    result.success(count)
                }

                "cancelAlarm" -> {
                    val id = call.argument<Int>("id") ?: 0
                    result.success(
                        if (id <= 0) false
                        else NativeAlarmScheduler.cancelAlarm(applicationContext, id),
                    )
                }

                "cancelAllAlarms" -> {
                    NativeAlarmScheduler.cancelAll(applicationContext)
                    result.success(true)
                }

                "getScheduledAlarms" -> {
                    val list = NativeAlarmScheduler.getScheduledAlarms(applicationContext)
                        .map { it.toMap() }
                    result.success(list)
                }

                "stopActiveAlarm" -> {
                    try {
                        val stopIntent = Intent(applicationContext, NativeAlarmService::class.java).apply {
                            action = NativeAlarmScheduler.ACTION_STOP_ALARM
                        }
                        applicationContext.startService(stopIntent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }

                "canScheduleExactAlarms" -> {
                    result.success(NativeAlarmScheduler.canScheduleExactAlarms(applicationContext))
                }

                "openExactAlarmSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        try {
                            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }

                "canUseFullScreenIntent" -> {
                    result.success(NativeAlarmScheduler.canUseFullScreenIntent(applicationContext))
                }

                "openFullScreenIntentSettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        try {
                            val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                                data = Uri.parse("package:$packageName")
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    } else {
                        result.success(true)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun handlePickBackupFile(result: MethodChannel.Result) {
        if (pendingBackupPickResult != null) {
            result.error("PICK_IN_PROGRESS", "File picker is already open", null)
            return
        }
        pendingBackupPickResult = result
        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(
                    Intent.EXTRA_MIME_TYPES,
                    arrayOf("application/zip", "application/x-zip-compressed", "application/octet-stream"),
                )
            }
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_CODE_PICK_BACKUP)
        } catch (e: Exception) {
            pendingBackupPickResult = null
            result.error("PICK_FAILED", e.message, null)
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQUEST_CODE_PICK_BACKUP) {
            val callback = pendingBackupPickResult
            pendingBackupPickResult = null
            if (callback == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return
            }
            val uri = data.data!!
            backupExecutor.execute {
                try {
                    val displayName = BackupManager.queryDisplayName(applicationContext, uri)
                        ?: "paapp_backup.zip"
                    val file = BackupManager.copyUriToCacheFile(
                        applicationContext,
                        uriString = uri.toString(),
                        preferredName = displayName,
                    )
                    runOnUiThread {
                        callback.success(
                            mapOf(
                                "path" to file.absolutePath,
                                "fileName" to displayName,
                            ),
                        )
                    }
                } catch (e: Exception) {
                    runOnUiThread {
                        callback.error("PICK_COPY_FAILED", e.message, null)
                    }
                }
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun hasReadSmsPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun handleRequestReadSmsPermission(result: MethodChannel.Result) {
        if (hasReadSmsPermission()) {
            result.success(true)
            return
        }
        if (pendingPermissionResult != null) {
            result.error(
                "PERMISSION_IN_PROGRESS",
                "SMS permission request is already in progress",
                null,
            )
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.READ_SMS),
            REQUEST_CODE_READ_SMS,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == REQUEST_CODE_READ_SMS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun queryCandidateInboxCursor(
        projection: Array<String>,
        sinceEpoch: Long,
    ): Cursor? {
        val sortOrder = "${Telephony.Sms.DATE} DESC"
        if (supportsKeywordSqlFilter) {
            val selection = "${Telephony.Sms.DATE} > ? AND (" +
                "${Telephony.Sms.BODY} LIKE ? OR " +
                "${Telephony.Sms.BODY} LIKE ? OR " +
                "${Telephony.Sms.BODY} LIKE ? OR " +
                "${Telephony.Sms.BODY} LIKE ? OR " +
                "${Telephony.Sms.BODY} LIKE ? OR " +
                "${Telephony.Sms.BODY} LIKE ? OR " +
                "${Telephony.Sms.BODY} LIKE ?)"
            val selectionArgs = arrayOf(
                sinceEpoch.toString(),
                "%مانده%",
                "%موجودی%",
                "%موجودي%",
                "%باقیمانده%",
                "%باقيمانده%",
                "%باقیمونده%",
                "%balance%",
            )
            try {
                return contentResolver.query(
                    Telephony.Sms.Inbox.CONTENT_URI,
                    projection,
                    selection,
                    selectionArgs,
                    sortOrder,
                )
            } catch (_: Exception) {
                supportsKeywordSqlFilter = false
            }
        }

        return contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            projection,
            "${Telephony.Sms.DATE} > ?",
            arrayOf(sinceEpoch.toString()),
            sortOrder,
        )
    }

    private fun handleCountCandidateInboxMessages(
        sinceEpoch: Long,
        result: MethodChannel.Result,
    ) {
        if (!hasReadSmsPermission()) {
            result.error(
                "PERMISSION_DENIED",
                "READ_SMS permission is not granted",
                null,
            )
            return
        }
        try {
            val count = queryCandidateInboxCursor(
                projection = arrayOf(Telephony.Sms._ID),
                sinceEpoch = sinceEpoch,
            )?.use { cursor -> cursor.count } ?: 0
            result.success(count)
        } catch (e: SecurityException) {
            result.error("PERMISSION_DENIED", e.message, null)
        } catch (e: Exception) {
            result.error("SMS_COUNT_ERROR", e.message, null)
        }
    }

    private fun handleReadCandidateInboxBatch(
        sinceEpoch: Long,
        offset: Int,
        limit: Int,
        result: MethodChannel.Result,
    ) {
        if (!hasReadSmsPermission()) {
            result.error(
                "PERMISSION_DENIED",
                "READ_SMS permission is not granted",
                null,
            )
            return
        }

        try {
            val messages = mutableListOf<Map<String, Any?>>()
            var totalCount = 0
            var visited = 0

            val projection = arrayOf(
                Telephony.Sms._ID,
                Telephony.Sms.ADDRESS,
                Telephony.Sms.BODY,
                Telephony.Sms.DATE,
            )

            queryCandidateInboxCursor(
                projection = projection,
                sinceEpoch = sinceEpoch,
            )?.use { cursor ->
                totalCount = cursor.count
                val idIdx = cursor.getColumnIndex(Telephony.Sms._ID)
                val addressIdx = cursor.getColumnIndex(Telephony.Sms.ADDRESS)
                val bodyIdx = cursor.getColumnIndex(Telephony.Sms.BODY)
                val dateIdx = cursor.getColumnIndex(Telephony.Sms.DATE)

                if (offset < totalCount && cursor.moveToPosition(offset)) {
                    do {
                        visited++
                        val id = if (idIdx >= 0) cursor.getLong(idIdx) else 0L
                        val sender =
                            if (addressIdx >= 0) cursor.getString(addressIdx) else ""
                        val body =
                            if (bodyIdx >= 0) cursor.getString(bodyIdx) else ""
                        val dateEpoch =
                            if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L

                        if (!sender.isNullOrBlank() &&
                            !body.isNullOrBlank() &&
                            dateEpoch > 0L
                        ) {
                            messages.add(
                                mapOf(
                                    "id" to id,
                                    "sender" to sender,
                                    "body" to body,
                                    "receivedAtEpoch" to dateEpoch,
                                ),
                            )
                        }
                    } while (visited < limit && cursor.moveToNext())
                }
            }

            val nextOffset = offset + visited
            val hasMore = nextOffset < totalCount

            result.success(
                mapOf(
                    "messages" to messages,
                    "nextOffset" to nextOffset,
                    "totalCount" to totalCount,
                    "hasMore" to hasMore,
                ),
            )
        } catch (e: SecurityException) {
            result.error("PERMISSION_DENIED", e.message, null)
        } catch (e: Exception) {
            result.error("SMS_READ_ERROR", e.message, null)
        }
    }
}
