# 开发日志：替换为 Flutter workmanager 包实现后台刷新

## 需求描述

之前的纯 Kotlin WorkManager + SharedPreferences 传 API Key 方案不生效，改为 Flutter `workmanager` 包，后台任务直接用 Dart 代码查数据库、调 API、更新小组件。

---

## 修改内容

### 涉及文件

| 文件 | 变更 |
|------|------|
| `pubspec.yaml` | 新增 `workmanager: ^0.9.0` 依赖 |
| `android/.../DeepseekBalanceWorker.kt` | **删除** — 不再需要 |
| `android/.../MainActivity.kt` | 还原为原始 FlutterActivity |
| `android/app/build.gradle.kts` | 移除 `work-runtime-ktx` 依赖 |
| `lib/services/widget_background_service.dart` | **新建** — WorkManager 初始化 + 注册 + 回调 |
| `lib/main.dart` | 初始化 WorkManager |
| `lib/app.dart` | 有账户时注册 15 分钟周期性任务 |
| `lib/widget_bridge/home_widget_bridge.dart` | 移除 `saveApiKey` / `clearApiKey` |
| `lib/providers/balance_provider.dart` | 移除 `saveApiKey` 调用 |

### 主要变更

* **删除** Kotlin `DeepseekBalanceWorker`，改为 `workmanager` Flutter 包
* 后台回调直接使用 `DatabaseService` 查 sqflite 获取 API Key
* 使用现有的 `ApiService.fetchBalance()`（与前台同一套代码）
* 使用现有的 `HomeWidgetBridge.updateBalance()` 更新小组件

---

## 技术方案

### 数据流

```
用户有账户 → registerPeriodicRefresh() 注册
                 ↓
WorkManager 每 15 分钟触发（仅限有网络时）
                 ↓
Dart 后台 isolate 启动
  → DatabaseService 查 sqflite 获取 API Key
  → ApiService.fetchBalance() 请求 DeepSeek API
  → HomeWidgetBridge.updateBalance() 更新小组件
  → saveBalanceSnapshot() 保存快照供前台显示
```

### 相比 Kotlin 方案的优势

| 维度 | 旧 (Kotlin Worker) | 新 (Flutter workmanager) |
|------|-------------------|------------------------|
| API Key 来源 | SharedPreferences（需 Flutter 侧同步） | **sqflite 直读**，始终一致 |
| HTTP 请求 | Kotlin HttpURLConnection 重写 | **复用 ApiService**，一致性好 |
| 组件更新 | Kotlin 直接构造 RemoteViews | **复用 HomeWidgetBridge**，一致性好 |
| 数据缓存 | Kotlin 写回 SharedPreferences | **复用 saveBalanceSnapshot** |
| 错误处理 | Java try-catch | Dart try-catch，和前台一致 |

---

## 验证结果

```bash
flutter pub get    → PASS
flutter analyze   → No issues found
flutter test      → All tests passed
```

---

## 后续优化

* 支持多账户轮询（当前使用第一个账户的 API Key）
* 可考虑配合 `home_widget` 的 `WidgetBackgroundCallback` 实现更紧的集成
