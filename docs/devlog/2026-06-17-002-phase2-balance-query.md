---
name: 第二阶段 — 余额查询核心功能
date: 2026-06-17
---

# 第二阶段开发日志：余额查询核心功能

## 需求描述
实现 DeepSeek 账户余额查询的端到端功能：API 调用 → 数据持久化 → 状态管理 → UI 展示，包含首次启动引导和定时自动刷新。

## 修改内容

### 涉及文件

| 文件 | 变更类型 |
|------|----------|
| `lib/services/database_service.dart` | 重写 — 单例模式、完整 CRUD、async init |
| `lib/services/api_service.dart` | 增强 — 401/403/429/500 友好错误消息 |
| `lib/providers/balance_provider.dart` | 重写 — DB 集成、自动刷新、缓存降级、超时处理 |
| `lib/providers/account_provider.dart` | 重写 — `fromMap` 数据库反序列化、DB 持久化 CRUD |
| `lib/app.dart` | 重写 — 三态启动流（加载→无账户→就绪） |
| `lib/pages/home_page.dart` | 重写 — 完整 UI 状态、刷新按钮、错误横幅 |
| `lib/main.dart` | 改造 — 先 `DatabaseService.init()` 再 `runApp` |
| `test/widget_test.dart` | 重写 — sqflite_common_ffi 测试环境 | 
| `pubspec.yaml` | 新增 `sqflite_common_ffi` 开发依赖 |

### 主要变更

**DatabaseService（单例模式）**
- `init()` → async 工厂，确保全局单次初始化
- 三表自动建表：`accounts` / `balance_snapshots` / `app_settings`
- 完整 CRUD：`saveAccount` / `getAllAccounts` / `deleteAccount` / `saveBalanceSnapshot` / `getLatestSnapshot`

**ApiService（友好错误消息）**
- 新增 `ApiException.userMessage`：401→Key无效 / 403→权限不足 / 429→频率限制 / 500→服务器错误

**BalanceProvider（DB + 定时刷新）**
- `fetchBalance()` → 成功后自动 `saveBalanceSnapshot` 到 DB
- `loadCachedBalance()` → 启动时优先展示上次缓存
- `startAutoRefresh()` → 按 `AppConstants.autoRefreshInterval`（5分钟）定时轮询
- 超时异常单独捕获（`TimeoutException`）

**App 启动流**
- `_AppStep.loading` → `_AppStep.noAccount`（弹窗引导输入 Key）→ `_AppStep.ready`（HomePage）
- 切换账号时自动重新开始查询和定时器

**HomePage（四态 UI）**
- 空状态 → 引导点击刷新
- 加载中 → 居中 spiner
- 错误态 → 错误图标 + 消息 + 重试按钮
- 正常态 → BalanceCard 列表 + 离线/错误横幅 + 自动刷新提示

## 验证结果

```
flutter analyze → No issues found
flutter test   → All tests passed
```

## 后续计划
第三阶段：多账户支持（CRUD 管理页 + 切换联动）+ 桌面小组件（home_widget 桥接）
