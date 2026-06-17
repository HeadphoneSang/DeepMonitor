---
name: 第一阶段 — 项目基础设施搭建
date: 2026-06-17
---

# 第一阶段开发日志：项目基础设施搭建

## 需求描述
为 DeepSeek Monitor 项目搭建完整的基础设施骨架，包括依赖引入、目录结构、全局常量配置、应用入口改造。

## 变更内容

### pubspec.yaml
- 更新项目描述为 "DeepSeek 账户余额监控桌面应用"
- 新增依赖：`provider`、`http`、`sqflite`、`path`、`intl`、`home_widget`
- 保留 `cupertino_icons`、`flutter_lints`

### 目录结构
建立完整模块化结构：
```
lib/
├── main.dart                      # 入口：MultiProvider 包裹
├── app.dart                       # MaterialApp 主题/路由配置
├── config/constants.dart          # 全局常量（API/间距/字号…）
├── models/balance_model.dart      # 余额数据模型（fromJson/toJson）
├── services/
│   ├── api_service.dart           # DeepSeek API 调用
│   └── database_service.dart      # sqflite 持久化
├── providers/
│   ├── balance_provider.dart      # 余额查询状态
│   └── account_provider.dart      # 多账户管理
├── widgets/
│   ├── balance_card.dart          # 余额展示卡片
│   ├── account_switcher.dart      # 账户切换下拉
│   ├── account_editor.dart        # 账户编辑表单
│   └── api_key_dialog.dart        # API Key 输入
├── pages/
│   ├── home_page.dart             # 主页
│   └── accounts_page.dart         # 账户管理页
└── widget_bridge/home_widget_bridge.dart  # 桌面小组件桥接
```

### 主要文件说明

#### `config/constants.dart`
提取所有魔法数字为命名常量：
- API 地址、超时、刷新间隔
- 数据库名称
- 4 级间距（xs/sm/md/lg/xl）
- 3 级圆角
- 5 级字号

#### `app.dart`
- 浅色/深色双主题，跟随系统
- Material 3 风格
- 占位主页 `_AppPlaceholder`（第二阶段将被替换）

#### `main.dart`
- `MultiProvider` 注入 `BalanceProvider` 和 `AccountProvider`
- `WidgetsFlutterBinding.ensureInitialized()` 确保插件初始化

### 其他文件
- 测试文件从计数器测试改为新 App 冒烟测试
- `account_provider.dart` 使用 `??=` 替代 `if` 赋值

## 验证结果
- `flutter pub get` — 37 个依赖全部解析成功
- `flutter analyze` — No issues found
- `flutter test` — 1/1 All tests passed

## 后续计划
第二阶段：实现余额查询核心功能（数据模型 → API 服务 → Provider → UI 展示 → API Key 管理）
