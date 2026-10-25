package com.example.peggy.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews
import com.example.peggy.MainActivity
import com.example.peggy.R

/**
 * AppWidgetProvider for Peggy 4x2 Medium Financial Overview & Quick-Add Shortcut Widget.
 */
class GlanceableBalanceWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_TOGGLE_PRIVACY = "com.example.peggy.ACTION_TOGGLE_PRIVACY"
        const val PREFS_NAME = "FlutterSharedPreferences"
        const val KEY_BALANCE = "flutter.widget_total_balance"
        const val KEY_PRIVACY = "flutter.widget_privacy_masked"
        const val KEY_TODAY_EXPENSE = "flutter.widget_today_expense"
        const val KEY_SAFE_TO_SPEND = "flutter.widget_safe_to_spend"
        const val KEY_PRIMARY_POCKET = "flutter.widget_primary_pocket"
        const val KEY_LAST_UPDATED = "flutter.widget_last_updated"
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_TOGGLE_PRIVACY) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val currentMask = prefs.getBoolean(KEY_PRIVACY, false)
            prefs.edit().putBoolean(KEY_PRIVACY, !currentMask).apply()

            val appWidgetManager = AppWidgetManager.getInstance(context)
            val ids = appWidgetManager.getAppWidgetIds(
                ComponentName(context, GlanceableBalanceWidgetProvider::class.java)
            )
            for (id in ids) {
                updateAppWidget(context, appWidgetManager, id)
            }
        }
    }

    private fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val formattedBalance = prefs.getString(KEY_BALANCE, "Rp 0") ?: "Rp 0"
        val isPrivacyMasked = prefs.getBoolean(KEY_PRIVACY, false)
        val todayExpense = prefs.getString(KEY_TODAY_EXPENSE, "Rp 0") ?: "Rp 0"
        val safeToSpend = prefs.getString(KEY_SAFE_TO_SPEND, "Rp 0") ?: "Rp 0"
        val primaryPocket = prefs.getString(KEY_PRIMARY_POCKET, "All Pockets") ?: "All Pockets"
        val lastUpdated = prefs.getString(KEY_LAST_UPDATED, "Just now") ?: "Just now"

        val displayBalance = if (isPrivacyMasked) "Rp ••••••••" else formattedBalance

        val views = RemoteViews(context.packageName, R.layout.widget_glanceable_balance_medium).apply {
            setTextViewText(R.id.tv_pocket_name, "• $primaryPocket")
            setTextViewText(R.id.tv_balance, displayBalance)
            setTextViewText(R.id.tv_today_expense, todayExpense)
            setTextViewText(R.id.tv_safe_to_spend, safeToSpend)
            setTextViewText(R.id.tv_last_updated, "Updated $lastUpdated")

            // Main widget container click -> Open Peggy Home
            val openAppIntent = Intent(Intent.ACTION_VIEW, Uri.parse("peggy://home")).apply {
                setClass(context, MainActivity::class.java)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPendingIntent = PendingIntent.getActivity(
                context, 100, openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setOnClickPendingIntent(R.id.widget_container, openAppPendingIntent)

            // Quick Add Expense Shortcut -> peggy://transaction/new?type=expense
            val addExpenseIntent = Intent(Intent.ACTION_VIEW, Uri.parse("peggy://transaction/new?type=expense")).apply {
                setClass(context, MainActivity::class.java)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val addExpensePendingIntent = PendingIntent.getActivity(
                context, 101, addExpenseIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setOnClickPendingIntent(R.id.btn_quick_expense, addExpensePendingIntent)

            // Quick Add Income Shortcut -> peggy://transaction/new?type=income
            val addIncomeIntent = Intent(Intent.ACTION_VIEW, Uri.parse("peggy://transaction/new?type=income")).apply {
                setClass(context, MainActivity::class.java)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val addIncomePendingIntent = PendingIntent.getActivity(
                context, 102, addIncomeIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setOnClickPendingIntent(R.id.btn_quick_income, addIncomePendingIntent)

            // Quick Scan QRIS Shortcut -> peggy://pay
            val scanQrisIntent = Intent(Intent.ACTION_VIEW, Uri.parse("peggy://pay")).apply {
                setClass(context, MainActivity::class.java)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val scanQrisPendingIntent = PendingIntent.getActivity(
                context, 103, scanQrisIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setOnClickPendingIntent(R.id.btn_quick_qris, scanQrisPendingIntent)

            // Toggle Privacy Button
            val togglePrivacyIntent = Intent(context, GlanceableBalanceWidgetProvider::class.java).apply {
                action = ACTION_TOGGLE_PRIVACY
            }
            val togglePrivacyPendingIntent = PendingIntent.getBroadcast(
                context, 104, togglePrivacyIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            setOnClickPendingIntent(R.id.btn_toggle_privacy, togglePrivacyPendingIntent)
        }

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }
}
