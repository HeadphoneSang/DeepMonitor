package com.example.deepseek_monitor

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.Toast
import es.antonborri.home_widget.HomeWidgetBackgroundWorker
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * 桌面小组件点击刷新接收器
 *
 * 流程：
 *   1. 点击小组件 → 系统投递 PendingIntent 到此 Receiver
 *   2. 弹 Toast "正在刷新…"（即时反馈）
 *   3. 从 SharedPreferences 读取当前余额数据，RemoteViews 仅改提示文字
 *   4. 转发到 home_widget 后台 Worker（启动 Flutter 引擎 → 执行 Dart 回调）
 *   5. 回调完成后 onUpdate 从 SharedPreferences 恢复「点此刷新」
 *
 * 安全性：提示文字是瞬时状态，进程被杀后：
 *   - 下次 onUpdate（打开 App / 定时刷新 / 再次点击）从 SharedPreferences 恢复真实数据
 *   - PendingIntent 目标类存在，点击继续工作
 *   - 不会永久卡死（区别于之前的 RemoteViews 全量替换且丢失 PendingIntent）
 */
class DeepseekWidgetRefreshReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        // 1. Toast 即时反馈（系统 UI，不持久化）
        Toast.makeText(context, "正在刷新…", Toast.LENGTH_SHORT).show()

        // 2. 读取当前 SharedPreferences 数据，保留余额显示，仅改提示文字
        val widgetData = HomeWidgetPlugin.getData(context)
        val totalBalance = widgetData.getString("total_balance", "$0.00") ?: "$0.00"
        val isAvailable = widgetData.getString("is_available", "false") ?: "false"
        val updatedAt = widgetData.getString("updated_at", "") ?: ""

        val views = RemoteViews(context.packageName, R.layout.deepseek_balance_widget)
        views.setTextViewText(R.id.widget_balance, totalBalance)
        views.setTextViewText(R.id.widget_hint, "刷新中…")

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

        val componentName = ComponentName(context, DeepseekBalanceWidgetProvider::class.java)
        val appWidgetManager = AppWidgetManager.getInstance(context)
        val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)
        for (appWidgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        // 3. 转发到 home_widget 的 WorkManager 后台任务
        HomeWidgetBackgroundWorker.enqueueWork(context, intent)
    }
}
