---
name: 第三阶段 — 多账户支持 + 桌面小组件
date: 2026-06-17
---

# 第三阶段开发日志：多账户支持 + 桌面小组件

## 需求描述
实现多账户切换管理功能，以及 Android 桌面小组件实时展示余额。

## 修改内容

### 3.1 多账户支持

| 文件 | 变更 |
|------|------|
| `lib/widgets/account_switcher.dart` | 重写 — 嵌入 AppBar 的下拉切换，显示当前账户 + check 标记 + 管理入口 |
| `lib/pages/accounts_page.dart` | 重写 — 完整 CRUD：列表（掩码 Key + 最后检查时间）+ 新增弹窗 + 编辑别名 + 滑动删除确认 |
| `lib/pages/home_page.dart` | 重写 — AccountSwitcher 集成、账户切换检测/自动刷新、自动跳过 async context lint |
| `lib/providers/account_provider.dart` | 新增 `updateAccountName` 方法 |
| `lib/providers/balance_provider.dart` | 新增 `switchAccountAndRefresh` 方法、`currentAccountId` 改为 public field |
| `lib/services/database_service.dart` | 新增 `updateAccountName` 方法 |

#### 多账户切换流程
```
AccountSwitcher 点击 → 选择账户 →
  ① accountProvider.switchAccount()
  ② HomePage build 检测 currentAccountId 不匹配 →
     balanceProvider.switchAccountAndRefresh()
       → stopAutoRefresh()
       → loadCachedBalance()
       → fetchBalance()
       → startAutoRefresh()
```

### 3.2 桌面小组件

#### Android 原生配置

| 文件 | 说明 |
|------|------|
| `res/layout/deepseek_balance_widget.xml` | 小组件布局：标题 + 余额 + 状态 + 更新时间 |
| `res/xml/deepseek_balance_widget_info.xml` | 小组件元信息：250×80dp、手动更新、可缩放 |
| `DeepseekBalanceWidgetProvider.kt` | 继承 `HomeWidgetProvider`，从 SharedPreferences 读取数据渲染 RemoteViews |
| `AndroidManifest.xml` | 注册 `APPWIDGET_UPDATE` receiver |

#### Flutter 桥接

| 文件 | 变更 |
|------|------|
| `lib/widget_bridge/home_widget_bridge.dart` | 完整实现 — `saveWidgetData` 推送余额/状态/时间 + `updateWidget` 触发刷新 |
| `lib/providers/balance_provider.dart` | `fetchBalance` 成功后自动 `unawaited(HomeWidgetBridge.updateBalance(...))` |

#### 数据流
```
fetchBalance() 成功 →
  HomeWidgetBridge.updateBalance()
    → saveWidgetData(total_balance, is_available, updated_at)
    → HomeWidget.updateWidget(androidName)
    → Android RemoteViews 刷新界面
```

## 验证结果
```
flutter analyze → No issues found
flutter test   → All tests passed
```

## 项目最终文件结构
```
lib/
├── main.dart                        # MultiProvider(Balance, Account) → App
├── app.dart                         # MaterialApp + 三态启动流
├── config/constants.dart            # 全局常量（无魔法数字）
├── models/balance_model.dart        # BalanceModel/BalanceInfo fromJson
├── services/
│   ├── api_service.dart             # DeepSeek API 调用 + 友好错误
│   └── database_service.dart        # sqflite 单例 + 三表 CRUD
├── providers/
│   ├── balance_provider.dart        # DB 缓存 + 自动刷新 + Widget 联动
│   └── account_provider.dart        # DB 持久化 + 多账户 CRUD
├── widgets/
│   ├── balance_card.dart            # 余额卡片（总/赠送/充值）
│   ├── account_switcher.dart        # AppBar 内嵌下拉切换
│   ├── account_editor.dart          # 账户编辑表单
│   └── api_key_dialog.dart          # API Key 输入弹窗
├── pages/
│   ├── home_page.dart               # 余额展示 + 四态 UI + 切换联动
│   └── accounts_page.dart           # 账户增删改查页
└── widget_bridge/
    └── home_widget_bridge.dart      # 桌面小组件数据桥接

android/app/src/main/
├── AndroidManifest.xml              # + Widget receiver
├── kotlin/.../DeepseekBalanceWidgetProvider.kt  # AppWidgetProvider 实现
├── res/layout/deepseek_balance_widget.xml       # Widget 布局
└── res/xml/deepseek_balance_widget_info.xml     # Widget 元信息
```
