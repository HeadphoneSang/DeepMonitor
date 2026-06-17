import 'package:home_widget/home_widget.dart';
import '../models/balance_model.dart';

/// 桌面小组件数据桥接
///
/// 封装 home_widget 插件，负责将余额数据推送到 Android 桌面小组件。
class HomeWidgetBridge {
  HomeWidgetBridge._();

  static const _androidName =
      'com.example.deepseek_monitor.DeepseekBalanceWidgetProvider';

  /// 更新桌面小组件余额数据显示
  static Future<void> updateBalance(BalanceModel balance) async {
    final totalBalance = balance.balanceInfos.isNotEmpty
        ? '￥${balance.balanceInfos.first.totalBalance}'
        : '￥0.00';

    await HomeWidget.saveWidgetData<String>('total_balance', totalBalance);
    await HomeWidget.saveWidgetData<String>(
      'is_available',
      balance.isAvailable.toString(),
    );
    await HomeWidget.saveWidgetData<String>(
      'granted_balance',
      balance.balanceInfos.isNotEmpty
          ? balance.balanceInfos.first.grantedBalance
          : '0.00',
    );
    await HomeWidget.saveWidgetData<String>(
      'topped_up_balance',
      balance.balanceInfos.isNotEmpty
          ? balance.balanceInfos.first.toppedUpBalance
          : '0.00',
    );
    await HomeWidget.saveWidgetData<String>('updated_at', _timeAgo());

    await HomeWidget.updateWidget(qualifiedAndroidName: _androidName);
  }

  static String _timeAgo() {
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return '更新时间: $time';
  }
}
