package com.example.peggy

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import com.example.peggy.widget.GlanceableBalanceSmallWidgetProvider
import com.example.peggy.widget.GlanceableBalanceWidgetProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val HOME_WIDGET_CHANNEL = "com.example.peggy/home_widget"
    private val BANK_LISTENER_CHANNEL = "com.example.peggy/bank_listener"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 1. Home Screen Widgets Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HOME_WIDGET_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val appWidgetManager = AppWidgetManager.getInstance(applicationContext)

                    // Update Medium Widget
                    val mediumIds = appWidgetManager.getAppWidgetIds(
                        ComponentName(applicationContext, GlanceableBalanceWidgetProvider::class.java)
                    )
                    if (mediumIds.isNotEmpty()) {
                        val mediumIntent = Intent(applicationContext, GlanceableBalanceWidgetProvider::class.java).apply {
                            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, mediumIds)
                        }
                        sendBroadcast(mediumIntent)
                    }

                    // Update Small Widget
                    val smallIds = appWidgetManager.getAppWidgetIds(
                        ComponentName(applicationContext, GlanceableBalanceSmallWidgetProvider::class.java)
                    )
                    if (smallIds.isNotEmpty()) {
                        val smallIntent = Intent(applicationContext, GlanceableBalanceSmallWidgetProvider::class.java).apply {
                            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, smallIds)
                        }
                        sendBroadcast(smallIntent)
                    }

                    result.success(true)
                }
                "isWidgetPinned" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val appWidgetManager = getSystemService(AppWidgetManager::class.java)
                        result.success(appWidgetManager != null && appWidgetManager.isRequestPinAppWidgetSupported)
                    } else {
                        result.success(false)
                    }
                }
                "requestPinWidget" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val appWidgetManager = getSystemService(AppWidgetManager::class.java)
                        if (appWidgetManager != null && appWidgetManager.isRequestPinAppWidgetSupported) {
                            val myProvider = ComponentName(this, GlanceableBalanceWidgetProvider::class.java)
                            val successCallback = PendingIntent.getBroadcast(
                                this,
                                0,
                                Intent(this, GlanceableBalanceWidgetProvider::class.java),
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                            )
                            appWidgetManager.requestPinAppWidget(myProvider, null, successCallback)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 2. Android Bank Notification Listener Channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BANK_LISTENER_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isNotificationListenerEnabled" -> {
                    val enabledPackages = NotificationManagerCompat.getEnabledListenerPackages(applicationContext)
                    result.success(enabledPackages.contains(packageName))
                }
                "openNotificationListenerSettings" -> {
                    val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(intent)
                    result.success(true)
                }
                "getBufferedNotifications" -> {
                    val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    val raw = prefs.getString("flutter.native_buffered_bank_notifications", "[]")
                    result.success(raw)
                }
                "clearNotificationBuffer" -> {
                    val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    prefs.edit().remove("flutter.native_buffered_bank_notifications").apply()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
