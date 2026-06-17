# 开发日志：移除加载状态，修复进程被杀后卡死

## 需求描述

之前的加载状态（「更新中...」）导致进程被杀后小组件永久卡死，即使重新打开 App 也无法恢复。

---

## 问题根因

自定义 BroadcastReceiver 用 `RemoteViews` 直接显示加载状态，但：

1. 进程被杀后，加载状态的 RemoteViews 丢失了点击 PendingIntent（或每次重建的 PendingIntent 不可用）
2. SharedPreferences 仍为旧值，但 RemoteViews 显示的是加载状态——两者不同步
3. 重新打开 App 后，如果 `fetchBalance` 调用失败，`HomeWidget.updateWidget()` 不被触发，`onUpdate` 不执行
4. RemoteViews 永远停在加载状态，点击无反应

三重修复尝试（加载状态加 PendingIntent、缓存启动恢复、AlarmManager 超时）均无法彻底解决根本矛盾——**RemoteViews 中间状态与数据持久层不同步**。

---

## 最终方案：无中间状态

**去掉所有加载状态，点击后没有任何中间视觉效果，后台刷新完成后直接更新为真实余额。**

### 涉及文件

| 文件 | 变更 |
|------|------|
| `android/.../DeepseekWidgetClickReceiver.kt` | **删除** — 不再需要 |
| `android/.../DeepseekWidgetRestoreReceiver.kt` | **删除** — 不再需要 |
| `android/.../DeepseekBalanceWidgetProvider.kt` | 改回 `HomeWidgetBackgroundIntent.getBroadcast()` |
| `android/.../AndroidManifest.xml` | 改回 `HomeWidgetBackgroundReceiver` |
| `lib/app.dart` | **保留** 启动时用缓存数据 `updateBalance()` 恢复小组件 |

### 保留的有益改动

| 改动 | 文件 | 作用 |
|------|------|------|
| `registerInteractivityCallback` | `main.dart` | 后台 Dart 回调刷新余额 |
| API 超时 15s + 失败恢复 | `main.dart` | 避免请求挂死 |
| 启动时缓存刷新小组件 | `app.dart` | 恢复进程被杀后的小组件状态 |
| Manifest 声明 receiver | `AndroidManifest.xml` | 解决广播跨进程送达问题 |

---

## 事件链路（最终版）

```
点击小组件
  ↓  HomeWidgetBackgroundIntent.getBroadcast()（不启动 Activity）
  ↓  HomeWidgetBackgroundReceiver（manifest 声明）
  ↓  WorkManager one-shot Worker
  ↓  新建 Flutter 引擎 → widgetRefreshCallback
  ↓  fetchBalance → HomeWidgetBridge.updateBalance()
  ↓  小组件更新（无中间状态，直接从旧值跳到新值）
```

---

## 验证结果

```bash
flutter build apk --release --split-per-abi  → PASS (3 ABIs)
```

---

## 经验总结

**RemoteViews 中间状态（显示「更新中...」）与 SharedPreferences 数据不同步是根本矛盾。**
对于 Android App Widget，最佳实践是：
1. 点击 → 后台刷新（无 UI 反馈）
2. 刷新完成 → 直接更新 RemoteViews
3. 避免使用 RemoteViews 显示任何「临时」状态
4. 启动时用持久化数据恢复小组件
