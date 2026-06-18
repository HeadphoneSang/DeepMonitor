# 开发日志：小组件点击 Toast 反馈 + 提示文字

## 需求描述

1. 点击桌面小组件时有即时反馈（避免无响应感）
2. 组件上显示「点此刷新」提示文字，告知用户可交互

---

## 问题背景

之前方案移除了 RemoteViews 加载状态（「更新中…」），因为进程被杀后 RemoteViews 永久卡死。但点击没有任何反馈，用户难以感知操作是否生效。

---

## 方案：自定义 BroadcastReceiver + Toast

不使用 RemoteViews 显示中间状态（会导致进程死卡死），改用**系统 Toast** 提供即时反馈：

```
点击小组件
  ↓  PendingIntent → DeepseekWidgetRefreshReceiver.onReceive
  ↓  Toast.makeText("正在刷新…")                    ← 即时反馈，不持久化
  ↓  HomeWidgetBackgroundWorker.enqueueWork()       ← 后台刷新
  ↓  Flutter 引擎 → widgetRefreshCallback → fetchBalance
  ↓  updateWidget → onUpdate → 显示新余额
```

### 涉及文件

| 文件 | 变更 |
|------|------|
| `android/.../DeepseekWidgetRefreshReceiver.kt` | **新建** — 弹 Toast + 转发 WorkManager |
| `android/.../DeepseekBalanceWidgetProvider.kt` | 改用 `PendingIntent.getBroadcast()` 指向自定义 Receiver |
| `android/.../AndroidManifest.xml` | 新增 `DeepseekWidgetRefreshReceiver` 声明 |
| `android/.../res/layout/deepseek_balance_widget.xml` | 新增「点此刷新」提示文字 |

---

## 关键设计决策

### 为何不使用 HomeWidgetBackgroundIntent.getBroadcast()

`HomeWidgetBackgroundIntent.getBroadcast()` 直接指向 home_widget 插件的 `HomeWidgetBackgroundReceiver`，该接收器会同步初始化 Flutter 引擎（阻塞），无法插入 Toast。自定义 Receiver 先弹 Toast 再入队 WorkManager，Toast 即时显示。

### 为何 Toast 安全

Toast 是系统 UI 组件，不依赖 App 进程存活，不经过 RemoteViews/SharedPreferences。进程被杀后 Toast 消失，下次点击重新显示，不会产生「卡死」状态。

### 提示文字样式

「点此刷新」使用低饱和度颜色（`#4A4D69`）和小字号（10sp），避免喧宾夺主，用户熟悉后可忽略。

---

## 验证结果

```bash
flutter build apk --release --split-per-abi  → PASS (3 ABIs)
```

## 经验总结

- Android App Widget 点击反馈的最佳实践：**Toast 即时提示 + 静默后台刷新**
- 禁止用 RemoteViews 显示临时状态（进程死卡死）
- 自定义 BroadcastReceiver 拥有完整控制链，比依赖插件内置 Receiver 更灵活

