# 将 API Key 从 SQLite 明文迁移到 FlutterSecureStorage

## 需求描述

API Key 以明文 TEXT 存入 SQLite `accounts` 表，Android ADB backup、根权限设备、Google Drive 云备份均可提取明文 Key。需要将 Key 迁移到 `flutter_secure_storage`（Android 底层 EncryptedSharedPreferences + Keystore）。

---

## 修改内容

涉及文件：

- `pubspec.yaml` — 新增 `flutter_secure_storage: ^9.2.4`
- `lib/services/database_service.dart` — 新增 `clearApiKey()`，`saveAccount()` 明文列写空串
- `lib/providers/account_provider.dart` — 核心改动，api_key 路由到 SecureStorage
- `lib/services/widget_background_service.dart` — WorkManager 回调改用 SecureStorage 读取
- `lib/main.dart` — Widget 点击刷新回调改用 SecureStorage 读取

---

## 技术方案

**安全两阶段迁移**：

1. `loadAccounts()` 优先从 `FlutterSecureStorage` 读 Key，fallback 到 SQLite 旧列
2. 一旦从旧列读到值 → 写入 SecureStorage → 清空 SQLite 该列
3. 新增账户时 SQLite 明文列直接写空串 `''`，Key 只存 SecureStorage
4. 删除账户时同步清理 SecureStorage

**背景 Isolate 兼容**：

WorkManager 和 home_widget 回调已在独立 isolate 中调用 `WidgetsFlutterBinding.ensureInitialized()`，Android 同进程下 Flutter plugin channel 可用，`FlutterSecureStorage()` 直接实例化使用。

---

## 关键代码

```dart
// AccountProvider.loadAccounts() — 迁移逻辑
String? apiKey = await _secureStorage.read(key: _storageKey(id));
if (apiKey == null) {
  apiKey = row['api_key'] as String?;
  if (apiKey != null && apiKey.isNotEmpty) {
    await _secureStorage.write(key: _storageKey(id), value: apiKey);
    await _dbService.clearApiKey(id);
  }
}
```

```dart
// 背景回调读取方式
final secureStorage = FlutterSecureStorage();
final apiKey = await secureStorage.read(key: 'api_key_$accountId') ?? '';
```

---

## 验证结果

```bash
flutter pub get    # OK
flutter analyze    # No issues found!
```

---

## 后续优化

- `AndroidManifest.xml` 加 `android:allowBackup="false"` 或排除 db
- 桌面小组件的 `saveWidgetData`（SharedPreferences 路径）是第二个暴露面，后续可考虑只传加密串
- 未来可彻底删掉 `api_key` 列（当前为兼容升级保留）
