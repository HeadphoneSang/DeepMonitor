import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/constants.dart';
import 'pages/home_page.dart';
import 'providers/account_provider.dart';
import 'providers/balance_provider.dart';
import 'services/widget_background_service.dart';
import 'widget_bridge/home_widget_bridge.dart';
import 'widgets/api_key_dialog.dart';

/// 应用根 Widget — 启动加载 + 主题配置
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

enum _AppStep { loading, noAccount, ready }

class _AppState extends State<App> {
  _AppStep _step = _AppStep.loading;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    final accountProvider = context.read<AccountProvider>();
    await accountProvider.loadAccounts();

    if (!mounted) return;

    if (accountProvider.accounts.isEmpty) {
      setState(() => _step = _AppStep.noAccount);
    } else {
      // 注册后台周期性刷新
      await registerPeriodicRefresh();
      await _startQuery(accountProvider.currentAccount!);
      setState(() => _step = _AppStep.ready);
    }
  }

  Future<void> _startQuery(AccountModel account) async {
    final balanceProvider = context.read<BalanceProvider>();
    balanceProvider.currentAccountId = account.id;
    // 先显示缓存
    await balanceProvider.loadCachedBalance(account.id!);
    // 立即用缓存数据更新小组件（恢复可点击状态 + 清除「更新中...」）
    final cached = balanceProvider.cachedBalance;
    if (cached != null) {
      unawaited(HomeWidgetBridge.updateBalance(cached));
    }
    // 再查询最新
    balanceProvider.fetchBalance(
      apiKey: account.apiKey,
      accountId: account.id,
    );
    // 启动定时刷新
    balanceProvider.startAutoRefresh(
      apiKey: account.apiKey,
      accountId: account.id,
    );
  }

  Future<void> _onApiKeySubmitted(String apiKey) async {
    final accountProvider = context.read<AccountProvider>();
    await accountProvider.addAccount(
      '默认账户',
      apiKey,
    );
    if (!mounted) return;
    await registerPeriodicRefresh();
    _startQuery(accountProvider.currentAccount!);
    setState(() => _step = _AppStep.ready);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DeepSeek Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(elevation: 2),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(elevation: 2),
      ),
      themeMode: ThemeMode.system,
      home: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_step) {
      case _AppStep.loading:
        return const _LoadingScreen();
      case _AppStep.noAccount:
        return _NoAccountScreen(onSubmitted: _onApiKeySubmitted);
      case _AppStep.ready:
        return const HomePage();
    }
  }
}

/// 启动加载屏幕
class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              '加载中...',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// 无账户时 — 引导输入 API Key
class _NoAccountScreen extends StatelessWidget {
  final ValueChanged<String> onSubmitted;

  const _NoAccountScreen({required this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('DeepSeek Monitor'),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.key, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                '欢迎使用 DeepSeek Monitor',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Text(
                '请先输入你的 DeepSeek API Key 以开始监控余额',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppConstants.spacingLg),
              FilledButton.icon(
                onPressed: () async {
                  final apiKey = await showDialog<String>(
                    context: context,
                    builder: (_) => const ApiKeyDialog(),
                  );
                  if (apiKey != null && apiKey.trim().isNotEmpty) {
                    onSubmitted(apiKey.trim());
                  }
                },
                icon: const Icon(Icons.login),
                label: const Text('输入 API Key'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
