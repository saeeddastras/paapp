package com.sdco.app.paapp

import android.Manifest
import android.content.pm.PackageManager
import android.database.Cursor
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val SMS_CHANNEL = "com.sdco.app.paapp/sms_inbox"
        private const val REQUEST_CODE_READ_SMS = 4101
        private const val DEFAULT_BATCH_LIMIT = 100
        private const val MAX_BATCH_LIMIT = 500
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var supportsKeywordSqlFilter: Boolean = true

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
