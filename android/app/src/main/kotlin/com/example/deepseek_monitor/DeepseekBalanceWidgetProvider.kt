package com.example.deepseek_monitor

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetProvider

class DeepseekBalanceWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val totalBalance = widgetData.getString("total_balance", "$0.00") ?: "$0.00"
        val isAvailable = widgetData.getString("is_available", "false") ?: "false"
        val updatedAt = widgetData.getString("updated_at", "") ?: ""

        // 点击小组件 → 后台刷新余额（不打开 App）
        val clickIntent = HomeWidgetBackgroundIntent.getBroadcast(context)

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(
                context.packageName,
                R.layout.deepseek_balance_widget
            )

            views.setTextViewText(R.id.widget_balance, totalBalance)

            if (isAvailable == "true") {
                views.setTextViewText(R.id.widget_status, "Available")
                views.setTextColor(
                    R.id.widget_status,
                    context.getColor(android.R.color.holo_green_light)
                )
            } else {
                views.setTextViewText(R.id.widget_status, "Unavailable")
                views.setTextColor(
                    R.id.widget_status,
                    context.getColor(android.R.color.holo_red_light)
                )
            }

            if (updatedAt.isNotEmpty()) {
                views.setTextViewText(R.id.widget_updated, updatedAt)
            }

            // 设置点击事件
            views.setOnClickPendingIntent(R.id.widget_layout, clickIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
