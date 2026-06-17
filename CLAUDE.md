# Claude Code 项目行为准则 - Flutter 桌面DEEPSEEK账户余额组件开发(DEEPSEEK_MONITOR)

## 核心原则（极简 Token 消耗模式）
- **防御性文件读取**：严禁盲目读取整个大文件或多个组件文件。在了解上下文前，必须优先使用行范围读取（line-range）或查看文件结构。
- **主动派生子任务**：当涉及复杂的 Android 原生 XML 布局设计、Kotlin 管道通信（HomeWidget 桥接）或 Workmanager 后台调度逻辑时，必须主动通过后台任务（Subagent/`--task`）隔离运行，完成后仅向主会话交付核心成果。
- **高纯度增量回复**：禁止完整重写整片 Widget 代码。在修改 UI 布局或逻辑时，仅提供关键变动的代码片段（Diff）或模块化的私有组件（Private Widgets），拒绝啰嗦的解释。

## 构建与运行指令
- 依赖获取：`flutter pub get`
- 代码规范检查：`flutter analyze`
- 运行单元测试：`flutter test`
- 自动生成代码（若涉及）：`dart run build_runner build --delete-conflicting-outputs`

## 架构与技术栈规范
- **语言标准**：Dart 3.x（开启严格空安全，尽可能使用 `const` 构造函数）。
- **桌面小组件实现方案**：
  - 必须使用 `home_widget` 插件作为 Flutter 与 Android 桌面的通信桥接。
  - 复杂的图形或折线图，必须在 Flutter 侧通过 `RepaintBoundary` 离屏渲染为图片，再将路径传递给 Android 端的 `ImageView` 展示。
- **状态管理**：本地局部状态和依赖注入严格使用 `Provider` 封装，禁止将复杂的业务/网络逻辑混入 UI 层。
- **本地持久化**：数据缓存及本地配置持久化，统一使用 `sqflite` 数据库进行管理。
- **组件拆分**：保持 Widget 树扁平。深度超过 3 层的嵌套必须拆分为独立的私有 `StatelessWidget`；禁止使用魔法数字（Magic Numbers），间距与尺寸必须抽取为常量。
## DEEPSEEK-MONITOR 开发指南
- 余额查看相关的接口文档 `API.md`
## 开发文档强制生成规范（MANDATORY）

### 文档生成原则

每完成一个独立用户需求（Feature、BugFix、Refactor、Optimization），必须同步生成对应开发文档。

禁止仅修改代码而不记录开发过程。

---

### 文档存储位置

项目根目录：

```text
docs/devlog/
```

文档命名规则：

```text
YYYY-MM-DD-HHMM-<feature-name>.md
```

示例：

```text
docs/devlog/
├── 2026-06-17-1030-balance-api.md
├── 2026-06-17-1145-home-widget-refresh.md
├── 2026-06-17-1530-workmanager-fix.md
```

---

### 文档内容模板

每个开发文档必须包含以下章节：

# 需求描述

用户原始需求：

...

---

# 修改内容

涉及文件：

* lib/xxx.dart
* lib/xxx_provider.dart

主要变更：

* 新增余额查询接口
* 增加 Provider 状态管理
* 增加异常处理

---

# 技术方案

方案说明：

...

原因：

...

替代方案：

...

---

# 关键代码

仅记录关键 Diff：

```dart
...
```

---

# 验证结果

执行：

```bash
flutter analyze
flutter test
```

结果：

```text
PASS
```

---

# 后续优化

* ...
* ...

````

---

### Claude Code执行要求

完成编码任务后必须执行：

1. 更新代码
2. 更新相关文档
3. 生成开发日志
4. 输出开发总结

禁止出现：

```text
代码已修改
````

而未同步生成开发文档。

---

### Token优化要求

开发文档只记录：

* 修改原因
* 技术决策
* 关键Diff

禁止复制完整源码。

单篇开发文档控制在：

```text
300~800字
```

之间。

---

### 文件写入策略

若当前环境支持文件系统操作：

自动创建：

```text
docs/devlog/
```

并写入 Markdown 文件。

若当前环境不支持写入：

输出完整 Markdown 内容供用户保存。

此规则优先级高于普通回复规则。
