package com.example.peggy.notification

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

/**
 * Android NotificationListenerService that captures incoming push notifications
 * from banking and e-wallet applications and buffers them for Peggy 1-tap auto-logging.
 */
class BankNotificationListenerService : NotificationListenerService() {

    companion object {
        const val PREFS_NAME = "FlutterSharedPreferences"
        const val KEY_BUFFERED_NOTIFS = "flutter.native_buffered_bank_notifications"

        val TARGET_PACKAGES = setOf(
            "com.bca",
            "com.bca.mybca",
            "com.bca.mobile",
            "com.bankmandiri.livin",
            "id.co.bankmandiri.livin",
            "id.co.bri.brimo",
            "id.co.bni.mobilebanking",
            "id.co.bni.wondr",
            "com.gojek.app",
            "com.gopay.wallet",
            "ovo.id",
            "id.dana",
            "com.shopee.id"
        )
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        super.onNotificationPosted(sbn)
        if (sbn == null) return

        val packageName = sbn.packageName ?: return

        // Verify if notification originates from monitored banking/e-wallet apps
        val isTargetApp = TARGET_PACKAGES.any { packageName.contains(it, ignoreCase = true) }
        if (!isTargetApp) return

        val extras = sbn.notification?.extras ?: return
        val title = extras.getString(Notification.EXTRA_TITLE) ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: ""

        if (text.isEmpty() && title.isEmpty()) return

        // Buffer caught notification to SharedPreferences for Flutter engine pickup
        bufferNotification(packageName, title, text, sbn.postTime)
    }

    private fun bufferNotification(packageName: String, title: String, body: String, timestamp: Long) {
        try {
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val raw = prefs.getString(KEY_BUFFERED_NOTIFS, "[]") ?: "[]"
            val array = JSONArray(raw)

            val item = JSONObject().apply {
                put("package", packageName)
                put("title", title)
                put("body", body)
                put("timestamp", timestamp)
            }

            array.put(item)
            prefs.edit().putString(KEY_BUFFERED_NOTIFS, array.toString()).apply()
        } catch (_: Exception) {
            // Best effort buffering
        }
    }
}
