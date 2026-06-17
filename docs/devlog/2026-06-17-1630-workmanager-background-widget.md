# 开发日志：WorkManager 后台定时刷新桌面小组件

## 需求描述

桌面小组件目前只在 App 前台运行时通过 `fetchBalance` 回调被动更新，App 切到后台后小组件数据停滞。需要在 Android 原生层添加 WorkManager 周期性后台任务，定时刷新余额并直接更新小组件。

---

## 修改内容

### 涉及文件

| 文件 | 变更类型 |
|------|----------|
| `android/app/build.gradle.kts` | 新增 `work-runtime-ktx:2.9.1` 依赖 |
| `android/.../DeepseekBalanceWorker.kt` | **新建** — WorkManager Worker 实现 |
| `android/.../MainActivity.kt` | 注册 30 分钟间隔的 PeriodicWorkRequest |
| `lib/widget_bridge/home_widget_bridge.dart` | 新增 `saveApiKey` / `clearApiKey` 方法 |
| `lib/providers/balance_provider.dart` | `fetchBalance` 中保存 API Key |

### 主要变更

* 新建 `DeepseekBalanceWorker` — 纯 Kotlin Worker，不依赖 Flutter 引擎
* Worker 读取 `HomeWidgetPreferences` 中的 API Key（与 `home_widget` 共享同一 SharedPreferences）
* 使用 `java.net.HttpURLConnection` 请求 DeepSeek API，`org.json.JSONObject` 解析
* 解析后直接更新 `RemoteViews` 并回写到 SharedPreferences
* 每 30 分钟触发一次，限制仅在有网络连接时运行
* Flutter 端在每次 `fetchBalance` 时将当前账户 API Key 写入 SharedPreferences

---

## 技术方案

### 架构决策：纯 Kotlin vs Flutter workmanager 包

**选择纯 Kotlin WorkManager**，未使用 Flutter 的 `workmanager` 插件：

| 维度 | 纯 Kotlin Worker | Flutter workmanager 包 |
|------|------------------|----------------------|
| 引擎开销 | 无（不加载 Flutter engine） | 每次触发需加载 Dart isolate |
| 电池影响 | 低 | 较高（引擎初始化耗电） |
| 插件注册 | 不依赖 | 需验证三方插件在后台可用 |
| API 复用 | 需在 Kotlin 侧重写 HTTP 请求 | 复用 `ApiService` |
| 复杂性 | 低（无需关心 registerPlugins） | 高（插件兼容 + 权限） |

小组件场景下数据量小、逻辑简单，纯 Kotlin 方案更轻量可靠。

### 数据流

```
添加账户 / 切换账户 / Auto-refresh
  → BalanceProvider.fetchBalance()
    → HomeWidgetBridge.saveApiKey(apiKey)        ← SharedPreferences 写入
    → apiService.fetchBalance(apiKey)            ← 正常前台查询

WorkManager 30min 触发
  → DeepseekBalanceWorker.doWork()
    → 读取 SharedPreferences("HomeWidgetPreferences") 中的 api_key
    → java.net.HttpURLConnection GET api.deepseek.com/user/balance
    → 解析 JSON → 构建 RemoteViews → AppWidgetManager.updateAppWidget
    → 回写新余额到 SharedPreferences（供下次 onUpdate 手动刷新）
```

### WorkManager 配置

- **间隔**: 30 分钟（Android WorkManager 最小周期 15 分钟）
- **约束**: 仅 `NetworkType.CONNECTED` 时运行
- **策略**: `ExistingPeriodicWorkPolicy.KEEP` — 应用重启不重复创建
- **重试**: 网络异常（ConnectException / SocketTimeout / IOException）自动指数退避重试

---

## 关键代码

### DeepseekBalanceWorker.kt 核心逻辑

```kotlin
class DeepseekBalanceWorker(appContext: Context, workerParams: WorkerParameters)
    : Worker(appContext, workerParams) {

    override fun doWork(): Result {
        val prefs = applicationContext.getSharedPreferences(
            "HomeWidgetPreferences", Context.MODE_PRIVATE)
        val apiKey = prefs.getString("api_key", null) ?: return Result.success()

        return try {
            val json = JSONObject(fetchBalance(apiKey))
            // 解析 totalBalance / isAvailable / grantedBalance / toppedUpBalance
            // → 遍历 widgetIds 构建 RemoteViews → updateAppWidget
            // → 回写 SharedPreferences
            Result.success()
        } catch (e: Exception) {
            if (e is ConnectException || e is SocketTimeoutException || e is IOException)
                Result.retry() else Result.failure()
        }
    }
}
```

---

## 验证结果

```bash
flutter pub get    → PASS
flutter analyze   → No issues found
flutter test      → All tests passed
```

---

## 后续优化

* 支持多账户轮询（当前使用最后活跃账户的 API Key）
* 添加小组件配置界面，可选择后台更新的账户
* 考虑 WorkManager 15 分钟间隔限制，可改用 JobScheduler + AlarmManager 实现更短周期
