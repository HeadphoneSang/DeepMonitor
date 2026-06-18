import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'models/balance_model.dart';
import 'providers/account_provider.dart';
import 'providers/balance_provider.dart';
import 'services/api_service.dart';
import 'services/database_service.dart';
import 'services/widget_background_service.dart';
import 'widget_bridge/home_widget_bridge.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 初始化本地数据库
  await DatabaseService.init();

  // 初始化 WorkManager 后台任务
  await initializeWorkmanager();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => BalanceProvider()),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
      ],
      child: const App(),
    ),
  );

  // 手动注册后台回调句柄（dispatcher + callback）
  // 注意：不能使用 HomeWidget.registerInteractivityCallback，
  // 因为它从 home_widget 包内部取 callbackDispatcher 句柄，
  // 在 AOT 编译下包内函数句柄可能为 null。
  // 这里将 dispatcher 定义在 App 代码中，确保句柄正确注册。
  const channel = MethodChannel('home_widget');
  final dispatcherHandle =
      ui.PluginUtilities.getCallbackHandle(appCallbackDispatcher)?.toRawHandle();
  final callbackHandle =
      ui.PluginUtilities.getCallbackHandle(widgetRefreshCallback)?.toRawHandle();

  if (dispatcherHandle != null && callbackHandle != null) {
    await channel.invokeMethod(
      'registerBackgroundCallback',
      [dispatcherHandle, callbackHandle],
    );
  } else {
    debugPrint(
      'WARNING: widget callback registration failed '
      '(dispatcher: $dispatcherHandle, callback: $callbackHandle)',
    );
  }
}

/// 后台 Flutter 引擎的入口回调（Dispatcer）
///
/// 当用户点击桌面小组件时，home_widget 后台 Worker 启动一个新 Flutter 引擎，
/// 以此函数作为入口。它设置方法通道监听，将实际工作分发给 [widgetRefreshCallback]。
/// 此函数定义在 App 代码中而非 home_widget 包内，以确保 release 编译时
/// 回调句柄能被正确识别。
@pragma('vm:entry-point')
Future<void> appCallbackDispatcher() async {
  const backgroundChannel = MethodChannel('home_widget/background');
  WidgetsFlutterBinding.ensureInitialized();

  backgroundChannel.setMethodCallHandler((call) async {
    final args = call.arguments as List<dynamic>;

    final callback =
        ui.PluginUtilities.getCallbackFromHandle(
              ui.CallbackHandle.fromRawHandle(args[0] as int),
            )
            as FutureOr<void> Function(Uri?);

    final rawUri = args[1] as String?;
    Uri? uri;
    if (rawUri != null) {
      uri = Uri.parse(rawUri);
    }

    await callback.call(uri);
  });

  await backgroundChannel.invokeMethod('HomeWidget.backgroundInitialized');
}

/// 桌面小组件点击时的后台刷新回调
///
/// 运行在独立的 Flutter 引擎（后台 Isolate）中，不打开 App。
/// 使用 @pragma('vm:entry-point') 确保不会被混淆器移除。
/// API 失败时自动从数据库恢复上次快照，防止卡在加载状态。
@pragma('vm:entry-point')
Future<void> widgetRefreshCallback(Uri? uri) async {
  try {
    await DatabaseService.init();
    final db = DatabaseService.instance;
    final accounts = await db.getAllAccounts();
    if (accounts.isEmpty) return;

    final account = accounts.first;
    // api_key 已迁移到 FlutterSecureStorage
    final secureStorage = FlutterSecureStorage();
    final apiKey = await secureStorage.read(key: 'api_key_${account['id']}') ?? '';
    final accountId = account['id'] as int;

    final apiService = ApiService();
    try {
      final balance = await apiService
          .fetchBalance(apiKey)
          .timeout(const Duration(seconds: 15));

      await HomeWidgetBridge.updateBalance(balance);
      await db.saveBalanceSnapshot(accountId, balance);
      apiService.dispose();
    } catch (e) {
      apiService.dispose();
      // API 失败 → 从数据库恢复上次快照
      await _restoreWidgetFromDb(accountId);
    }
  } catch (_) {
    // 数据库初始化失败，静默处理
  }
}

/// 从数据库恢复上次成功快照并更新小组件
Future<void> _restoreWidgetFromDb(int accountId) async {
  try {
    final db = DatabaseService.instance;
    final snapshot = await db.getLatestSnapshot(accountId);
    if (snapshot == null) return;

    final balance = BalanceModel(
      isAvailable: snapshot['is_available'] == 1,
      balanceInfos: [
        BalanceInfo(
          currency: 'USD',
          totalBalance: snapshot['total_balance'] as String,
          grantedBalance: snapshot['granted_balance'] as String,
          toppedUpBalance: snapshot['topped_up_balance'] as String,
        ),
      ],
    );
    await HomeWidgetBridge.updateBalance(balance);
  } catch (_) {}
}
