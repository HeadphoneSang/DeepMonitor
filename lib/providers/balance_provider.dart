import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/constants.dart';
import '../models/balance_model.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../widget_bridge/home_widget_bridge.dart';

/// 余额查询状态管理
class BalanceProvider extends ChangeNotifier {
  final ApiService _apiService;
  final DatabaseService _dbService;
  Timer? _refreshTimer;

  BalanceModel? _balance;
  BalanceModel? _cachedBalance;
  bool _loading = false;
  String? _error;
  int? currentAccountId;

  BalanceProvider({ApiService? apiService, DatabaseService? dbService})
      : _apiService = apiService ?? ApiService(),
        _dbService = dbService ?? DatabaseService.instance;

  BalanceModel? get balance => _balance;
  BalanceModel? get cachedBalance => _cachedBalance;
  bool get loading => _loading;
  String? get error => _error;

  /// 查询余额（可选指定 apiKey，省略则从当前账户加载）
  Future<void> fetchBalance({String? apiKey, int? accountId}) async {
    if (apiKey == null || apiKey.isEmpty) {
      _error = '请先输入 API Key';
      notifyListeners();
      return;
    }
    currentAccountId = accountId ?? currentAccountId;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _balance = await _apiService.fetchBalance(apiKey);
      _cachedBalance = _balance;
      _error = null;

      // 保存快照
      if (currentAccountId != null) {
        await _dbService.saveBalanceSnapshot(currentAccountId!, _balance!);
      }

      // 更新桌面小组件
      unawaited(HomeWidgetBridge.updateBalance(_balance!));
    } on ApiException catch (e) {
      _error = e.userMessage;
      // 有缓存则保留上次数据
    } on TimeoutException {
      _error = '请求超时，请检查网络';
    } catch (e) {
      _error = '网络请求失败: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// 从本地缓存加载最近快照
  Future<void> loadCachedBalance(int accountId) async {
    final snapshot = await _dbService.getLatestSnapshot(accountId);
    if (snapshot != null) {
      _cachedBalance = BalanceModel(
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
      notifyListeners();
    }
  }

  /// 启动定时自动刷新
  void startAutoRefresh({required String apiKey, int? accountId}) {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      AppConstants.autoRefreshInterval,
      (_) => fetchBalance(apiKey: apiKey, accountId: accountId),
    );
  }

  /// 停止自动刷新
  void stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// 切换账户并立即刷新（停止旧定时器、加载新数据、启动新定时器）
  void switchAccountAndRefresh({required String apiKey, required int accountId}) {
    currentAccountId = accountId;
    stopAutoRefresh();
    loadCachedBalance(accountId);
    fetchBalance(apiKey: apiKey, accountId: accountId);
    startAutoRefresh(apiKey: apiKey, accountId: accountId);
  }

  @override
  void dispose() {
    stopAutoRefresh();
    _apiService.dispose();
    super.dispose();
  }
}
