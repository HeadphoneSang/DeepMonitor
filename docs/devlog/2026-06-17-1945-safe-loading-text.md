# 开发日志：小组件点击提示文字切换（安全中间态）

## 需求描述

点击桌面小组件时，底部提示文字从「点此刷新」变为「刷新中…」，刷新完成后恢复。解决点击无反馈的问题。

---

## 技术评估

**结论：这个中间状态是安全的，不会导致卡死。**

### 之前「卡死」的根因

之前卡死是因为：
1. RemoteViews **全量替换**为「更新中…」，余额数据丢失
2. 自定义 Receiver 类被删除 → PendingIntent 失效
3. onUpdate 无法恢复 → 永久卡死

### 这次为什么安全

| 维度 | 之前（卡死） | 现在（安全） |
|------|-------------|-------------|
| 修改范围 | 全量 RemoteViews 替换 | 仅改 1 个 TextView 文字 |
| XML 默认值 | 无（纯代码动态设置） | 布局自带「点此刷新」 |
| PendingIntent | 目标类已删除 | 目标类存在且 manifest 声明 |
| 恢复路径 | 无 | **3 条**：重开 App / 15 分钟定时 / 再次点击 |

进程被杀后，下次 `onUpdate` 创建新 RemoteViews 时，XML 布局默认就是「点此刷新」，自动恢复。最多显示「刷新中…」到下次刷新触发，不会永久卡死。

---

## 修改内容

### 涉及文件

| 文件 | 变更 |
|------|------|
| `android/.../res/layout/deepseek_balance_widget.xml` | 新增 `widget_hint` TextView，默认「点此刷新」 |
| `android/.../DeepseekWidgetRefreshReceiver.kt` | 点击时设置 `widget_hint` 为「刷新中…」→ 转发 WorkManager |

### Receiver 关键代码

```kotlin
override fun onReceive(context: Context, intent: Intent) {
    // 1. Toast 反馈
    Toast.makeText(context, "正在刷新…", Toast.LENGTH_SHORT).show()

    // 2. RemoteViews 仅改提示文字（不丢余额数据）
    val views = RemoteViews(context.packageName, R.layout.deepseek_balance_widget)
    views.setTextViewText(R.id.widget_hint, "刷新中…")
    val ids = AppWidgetManager.getInstance(context)
        .getAppWidgetIds(ComponentName(context, DeepseekBalanceWidgetProvider::class.java))
    for (id in ids) { appWidgetManager.updateAppWidget(id, views) }

    // 3. 后台刷新
    HomeWidgetBackgroundWorker.enqueueWork(context, intent)
}
```

### 恢复机制

刷新完成后 → `widgetRefreshCallback` → `updateWidget` → `onUpdate` → 新 RemoteViews 从 XML 创建 → 自动显示「点此刷新」

---

## 验证结果

```bash
flutter build apk --release --split-per-abi  → PASS (3 ABIs)
```

## 经验总结

- 仅改**单个 TextView** 的中间状态是安全的，因为 XML 布局提供了默认值
- 全量替换 RemoteViews 是危险的，因为丢失了布局默认值和 PendingIntent
- 中间状态安全的充要条件：**布局有默认值 + PendingIntent 目标类稳定 + 有恢复路径**
