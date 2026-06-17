# DeepSeek Monitor — 开发目标文档

> 项目概述：Flutter 桌面应用，用于监控 DeepSeek 账户余额，支持多账户管理及 Android 桌面小组件展示。

---

## 一、技术栈

| 层面 | 选型 | 说明 |
|------|------|------|
| 语言 | Dart 3.x | 严格空安全，优先 `const` 构造函数 |
| UI 框架 | Flutter | 支持 Android / iOS / Linux / macOS / Windows / Web |
| 状态管理 | Provider | 局部状态与依赖注入，禁止业务逻辑混入 UI 层 |
| 本地持久化 | sqflite | 数据缓存及配置持久化 |
| HTTP | `http` 包 | 调用 DeepSeek 余额 API |
| 桌面小组件 | `home_widget` | Flutter 与 Android 桌面的通信桥接 |
| 代码规范 | `flutter_lints` | 严格遵循 lint 规则 |

---

## 二、项目目录结构

```
lib/
├── main.dart                        # 应用入口，运行 Provider 配置
├── app.dart                         # MaterialApp 主题与路由配置
├── config/
│   └── constants.dart               # API URL、默认超时、间距尺寸常量
├── models/
│   └── balance_model.dart           # 余额响应数据模型（JSON 序列化/反序列化）
├── services/
│   ├── api_service.dart             # DeepSeek API 调用（Bearer Token 认证、错误处理）
│   └── database_service.dart        # sqflite 持久化（API Key、账户列表、余额快照）
├── providers/
│   ├── balance_provider.dart         # 余额查询状态管理（加载/数据/错误/定时刷新）
│   └── account_provider.dart         # 多账户管理状态（增删改查、当前选中）
├── widgets/
│   ├── balance_card.dart             # 余额展示卡片（总余额/赠送/充值）
│   ├── account_switcher.dart         # 多账户切换下拉组件
│   ├── account_editor.dart           # 账户新增/编辑表单
│   └── api_key_dialog.dart           # API Key 输入对话框
├── pages/
│   ├── home_page.dart                # 主页（余额展示 + 账户切换）
│   └── accounts_page.dart            # 账户管理页（列表 / 新增 / 编辑 / 删除）
└── widget_bridge/                    # 桌面小组件桥接
    └── home_widget_bridge.dart        # home_widget 数据更新与回调处理
```

---

## 三、分阶段开发计划

### 第一阶段：项目基础设施搭建

**目标：** 搭建项目骨架，完成依赖引入与空项目可运行验证。

| 任务 | 详细内容 |
|------|----------|
| 1.1 添加依赖 | `pubspec.yaml` 引入 `provider`、`http`、`sqflite`、`path`、`home_widget`、`intl` |
| 1.2 建立目录 | 按上述结构创建 `lib/` 下所有目录及占位文件 |
| 1.3 配置常量 | `constants.dart`：API 地址 `https://api.deepseek.com/user/balance`、超时时间 15s 、间距/圆角/字号常量 |
| 1.4 改造入口 | `main.dart` 升级为 `MultiProvider` 包裹，`app.dart` 配置 MaterialApp 主题（深色/浅色） |
| 1.5 验证 | `flutter pub get` → `flutter analyze` → `flutter run` 确保空项目正常启动 |

**产出物：** 可运行的 Flutter 桌面应用骨架，无业务功能。

---

### 第二阶段：核心功能 — 余额查询

**目标：** 实现单账户的余额查询、展示与本地持久化。

| 任务 | 详细内容 | 接口/模型 |
|------|----------|-----------|
| 2.1 数据模型 | 定义 `BalanceModel`、`BalanceInfo` 类，支持 `fromJson` / `toJson` | `GET /user/balance` 响应体 |
| 2.2 API 服务 | `ApiService.balance(String apiKey)` → `Future<BalanceModel>`，处理 401/403/429/500 错误 | Bearer Token 认证 |
| 2.3 数据库服务 | `DatabaseService` 单例：`init()`、`saveApiKey()`、`getApiKey()`、`saveBalanceSnapshot()`、`getBalanceHistory()` | sqflite 建表 |
| 2.4 余额 Provider | `BalanceProvider`：`fetchBalance()`、状态 `loading/data/error`、定时自动刷新（默认 5 分钟） | — |
| 2.5 主页 UI | `HomePage` + `BalanceCard`：显示总余额、赠送余额、充值余额、可用状态、货币符号 | USD 格式化 |
| 2.6 API Key 管理 | 首次启动弹出 `ApiKeyDialog` 输入 Key → 存入 sqflite → 自动查询 | — |
| 2.7 错误处理 | 网络异常 → 显示上次缓存数据 + 刷新按钮；401 → 提示 Key 无效 | — |

**产出物：** 完整的单账户余额查询与展示功能，数据本地持久化。

---

### 第三阶段：多账户支持 + 桌面小组件

#### 3.1 多账户支持

**目标：** 支持添加/切换/删除多个 DeepSeek API Key。

| 任务 | 详细内容 |
|------|----------|
| 3.1.1 账户数据模型 | `AccountModel`：`id`、`name`（别名）、`apiKey`、`createdAt`、`lastCheckedAt` |
| 3.1.2 账户数据库 | sqflite 新增 `accounts` 表，`DatabaseService` 增加 CRUD 方法 |
| 3.1.3 账户 Provider | `AccountProvider`：账户列表、当前选中账户、`addAccount()`、`removeAccount()`、`switchAccount()` |
| 3.1.4 账户切换 UI | `AccountSwitcher` 下拉组件（主页顶部），显示当前账户别名，快速切换 |
| 3.1.5 账户管理页 | `AccountsPage`：账户列表（别名 + 掩码 Key + 最后检查时间）→ 新增 / 编辑别名 / 删除（滑动删除确认） |
| 3.1.6 余额联动 | 切换账户 → `BalanceProvider` 自动使用新账户 Key 刷新余额 |

#### 3.2 桌面小组件

**目标：** Android 桌面添加 DeepSeek 余额小组件，实时展示余额信息。

| 任务 | 详细内容 |
|------|----------|
| 3.2.1 home_widget 配置 | Android 端按照 `home_widget` 插件文档配置 `AndroidManifest.xml` 及 `AppWidgetProvider` |
| 3.2.2 桥接服务 | `HomeWidgetBridge` 封装：`updateBalanceWidget(BalanceModel)` → 调用 `HomeWidget.saveWidgetData()` + `HomeWidget.updateWidget()` |
| 3.2.3 小组件 UI | 定义 Android Widget 布局（XML）：显示总余额、可用状态、货币符号、更新时间 |
| 3.2.4 数据同步 | 每次 `fetchBalance()` 成功后自动调用桥接更新小组件 |
| 3.2.5 复杂图形处理 | 若小组件需要图表元素 → Flutter 侧 `RepaintBoundary` 离屏渲染为图片 → 路径传给 Android `ImageView`（当前阶段预留接口，暂不实现） |

**产出物：** 支持多账户管理切换 + Android 桌面小组件实时展示余额。

---

## 四、编码规范（强制）

| 规范 | 要求 |
|------|------|
| 空安全 | Dart 3.x 严格空安全，避免 `late` 关键字 |
| const 优先 | 所有可能的 Widget、样式、常量使用 `const` |
| Widget 树深度 | 不超过 3 层嵌套 → 超标拆分为私有 `StatelessWidget` |
| 魔法数字 | 间距/尺寸/圆角/字号全部抽取为 `constants.dart` 命名常量 |
| 业务分离 | Provider/Service 层处理逻辑，Widget 层只负责渲染 |
| 增量修改 | 修改只提供 Diff 或关键代码段，不重写整片代码 |
| lint | `flutter analyze` 零警告 |

---

## 五、API 参考

接口文档详见 [API.md](API.md)，核心端点：

```
GET https://api.deepseek.com/user/balance
Authorization: Bearer <api_key>

Response:
{
  "is_available": true,
  "balance_infos": [
    {
      "currency": "USD",
      "total_balance": "100.00",
      "granted_balance": "50.00",
      "topped_up_balance": "50.00"
    }
  ]
}
```

---

## 六、开发日志规范

每次功能开发 / Bug 修复 / 重构需要记录开发日志，存放在 `docs/devlog/` 目录，文件名格式：

```
YYYY-MM-DD-HHmm-简要描述.md
```

日志内容包含：
- 需求描述
- 变更内容
- 技术方案
- 关键代码 Diff
- 验证结果

---

*本文档作为项目开发的目标纲领，随开发推进可补充细化。*
