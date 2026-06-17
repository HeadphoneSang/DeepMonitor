# 桌面小组件点击事件开发经验

## 概述

Flutter 桌面小组件（Android）点击交互有三种模式：

1. **打开 App**（标准行为）：点击 → 打开主界面
2. **后台刷新**（不打开 App）：点击 → 后台回调 → 刷新数据 → 更新小组件
3. **混合**：点击 → 打开 App + 自动触发刷新

---

## 技术选型：home_widget 插件（v0.9.x）

### 点击 PendingIntent 三种类型

| Intent 类型 | 效果 | 使用场景 |
|-------------|------|----------|
| `HomeWidgetLaunchIntent.getActivity()` | 打开 MainActivity | 标准小组件行为 |
| `HomeWidgetBackgroundIntent.getBroadcast()` | 发送广播到插件内置 receiver | **纯后台刷新（推荐）** + manifest 声明 receiver |
| 自定义 PendingIntent | 显式 Intent 指向自己的 Receiver | 需要自定义逻辑（不推荐用于加载状态） |

### 对应 Dart API

| PendingIntent 类型 | Dart 监听方式 | 回调运行环境 |
|--------------------|--------------|--------------|
| LaunchIntent | `HomeWidget.widgetClicked` stream | 主 Isolate（需 App 进程存活） |
| BackgroundIntent | `HomeWidget.registerInteractivityCallback()` | **独立 Flutter 引擎**（新 Isolate） |

---

## 关键实现模式

### 1. 后台刷新（不打开 App）

**Kotlin 侧（WidgetProvider）：**

```kotlin
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetProvider

class MyWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val clickIntent = HomeWidgetBackgroundIntent.getBroadcast(context)
        // ...
        views.setOnClickPendingIntent(R.id.widget_layout, clickIntent)
        appWidgetManager.updateAppWidget(appWidgetId, views)
    }
}
```

**Dart 侧（main.dart）：**

```dart
import 'package:home_widget/home_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ... 初始化数据库、WorkManager ...
  runApp(/* ... */);

  // 注册后台交互回调（不打开 App）
  await HomeWidget.registerInteractivityCallback(widgetRefreshCallback);
}

@pragma('vm:entry-point')
Future<void> widgetRefreshCallback(Uri? uri) async {
  try {
    // 回调运行在独立 Flutter 引擎中
    // 需要重新初始化资源（数据库、API 客户端等）
    await DatabaseService.init();
    // ... 读取数据，调用 API，更新小组件 ...
  } catch (_) {
    // 静默失败
  }
}
```

---

## 踩坑记录

### 坑 1：BroadcastReceiver 必须在 Manifest 中声明

**问题：** `HomeWidgetBackgroundIntent.getBroadcast()` 不生效，点击无反应。

**原因：** `home_widget` 插件的 `AndroidManifest.xml` 为空：
```xml
<manifest package="es.antonborri.home_widget" />
```
`HomeWidgetBackgroundReceiver` 未声明。广播 PendingIntent 由**系统/启动器进程**触发，跨进程送达广播接收器必须在 manifest 中显式声明。

**修复：** 在 App 的 `AndroidManifest.xml` 中添加：
```xml
<receiver
    android:name="es.antonborri.home_widget.HomeWidgetBackgroundReceiver"
    android:exported="true" />
```

### 坑 2：Launch vs Broadcast 的区别

| 维度 | `getActivity()` | `getBroadcast()` |
|------|----------------|------------------|
| 触发组件 | Activity | BroadcastReceiver |
| Manifest 要求 | Activity 默认已声明 | receiver 必须显式声明 |
| 进程要求 | 即使 App 被杀也能启动 | receiver 需 manifest 声明才能被系统唤醒 |
| 用户感知 | 打开 App | 无感知（后台） |

### 坑 3：后台回调在独立 Isolate 中运行

`registerInteractivityCallback` 的回调运行在 `home_widget` 新建的 **Flutter 引擎**（独立 Isolate）中：

- **静态变量不共享**：`DatabaseService.instance` 在主 Isolate 的值在后台不可用，需要重新 `DatabaseService.init()`
- **插件自动注册**：新 Flutter 引擎会自动调用 `GeneratedPluginRegistrant.registerWith()`，所有插件（sqflite、http、home_widget 等）都可用
- **`@pragma('vm:entry-point')` 必须加**：回调函数需要此注解防止混淆器移除，否则 `PluginUtilities.getCallbackHandle()` 找不到

### 坑 4：RemoteViews 更新后需重新应用

APK 更新后，小组件的 RemoteViews（含 PendingIntent）不会自动刷新。需要：

1. 用户打开 App → `fetchBalance()` → `HomeWidget.updateWidget()` → 触发 `onUpdate` → 应用新 RemoteViews
2. 或移除小组件重新添加

### 坑 5：禁止用 RemoteViews 显示临时状态（致命）

**问题：** 点击小组件后，用 `RemoteViews` 直接显示「更新中...」作为加载反馈。进程被杀后，RemoteViews 永久卡在加载状态，与 SharedPreferences 数据不同步，即使重新打开 App 也无法恢复。

**根因：** RemoteViews 的中间状态是**瞬时**的——进程死亡后，RemoteViews 状态丢失，但数据持久层（SharedPreferences）没有同步更新。App 重启后的 `onUpdate` 依赖 SharedPreferences 恢复视图，但 RemoteViews 的「加载状态」是直接通过 `AppWidgetManager.updateAppWidget()` 设置的，不经过 SharedPreferences，因此无法自动恢复。

**修复：** 彻底移除 RemoteViews 中间状态，点击没有任何视觉效果，后台刷新完成后直接更新为真实余额。

```diff
- ❌ 点击 → RemoteViews 显示「更新中...」→ 后台刷新 → 更新为真实余额
+ ✅ 点击 → 后台刷新 → 刷新完成 → 直接更新 RemoteViews（无中间状态）
```

**经验法则：**
- RemoteViews 只用于显示**最终状态**，不用于显示临时状态
- 需要反馈时，用系统级提示（Toast/Notification），不要改 RemoteViews
- 启动时从 SharedPreferences 恢复小组件，确保状态一致

---

## 推荐方案

对于「点击小组件刷新数据」需求：

1. **Kotlin 侧**：`HomeWidgetBackgroundIntent.getBroadcast()` + manifest 声明 `HomeWidgetBackgroundReceiver`
2. **Dart 侧**：`HomeWidget.registerInteractivityCallback()` + `@pragma('vm:entry-point')` 顶层函数
3. **兜底**：15 分钟 WorkManager 周期性任务，进程被杀时保障数据更新
4. **启动恢复**：App 启动时用缓存数据调用 `HomeWidgetBridge.updateBalance()`，确保小组件状态与数据同步

---

## 参考

- `home_widget` 版本 0.9.3
- `AndroidManifest.xml` 中 receiver 声明规则
- `FlutterEngine(context)` 的 `automaticallyRegisterPlugins` 默认为 `true`
