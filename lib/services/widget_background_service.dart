import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:workmanager/workmanager.dart';
import 'api_service.dart';
import 'database_service.dart';
import '../widget_bridge/home_widget_bridge.dart';

const String _taskName = 'widgetBalanceUpdate';

/// 初始化 WorkManager（在 main() 中调用一次）
Future<void> initializeWorkmanager() async {
  await Workmanager().initialize(
    _callbackDispatcher,
  );
}

/// 注册 15 分钟周期性后台刷新任务
Future<void> registerPeriodicRefresh() async {
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(
      networkType: NetworkType.connected,
    ),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
}

/// 后台任务回调（顶层函数，运行在独立 isolate）
@pragma('vm:entry-point')
void _callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    if (taskName != _taskName) return true;

    try {
      await DatabaseService.init();
      final db = DatabaseService.instance;
      final accounts = await db.getAllAccounts();
      if (accounts.isEmpty) return true;

      // 使用第一个账户（与桌面小组件一致）
      final account = accounts.first;
      final accountId = account['id'] as int;
      // api_key 已迁移到 FlutterSecureStorage
      final secureStorage = FlutterSecureStorage();
      final apiKey = await secureStorage.read(key: 'api_key_$accountId') ?? '';

      final apiService = ApiService();
      final balance = await apiService.fetchBalance(apiKey);

      // 更新桌面小组件
      await HomeWidgetBridge.updateBalance(balance);

      // 保存余额快照（回到前台时展示）
      await db.saveBalanceSnapshot(accountId, balance);

      apiService.dispose();
      return true;
    } catch (e) {
      return false;
    }
  });
}
