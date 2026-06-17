import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/constants.dart';
import '../providers/account_provider.dart';
import '../providers/balance_provider.dart';
import '../widgets/account_switcher.dart';
import '../widgets/balance_card.dart';
import 'accounts_page.dart';

/// 主页 — 余额展示 + 刷新 + 账户切换
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void _refreshBalance(BuildContext context) {
    final bp = context.read<BalanceProvider>();
    final ap = context.read<AccountProvider>();
    final ak = ap.currentApiKey;
    final aid = ap.currentAccount?.id;
    if (ak != null && aid != null && !bp.loading) {
      bp.fetchBalance(apiKey: ak, accountId: aid);
    }
  }

  void _switchAccount(BuildContext context, AccountProvider ap) {
    final account = ap.currentAccount;
    if (account == null) return;
    final bp = context.read<BalanceProvider>();
    bp.switchAccountAndRefresh(
      apiKey: account.apiKey,
      accountId: account.id!,
    );
  }

  void _openAccountsPage(BuildContext context) async {
    final navigator = Navigator.of(context);
    final ap = context.read<AccountProvider>();
    final bp = context.read<BalanceProvider>();
    await navigator.push(
      MaterialPageRoute(builder: (_) => const AccountsPage()),
    );
    final account = ap.currentAccount;
    if (account != null) {
      bp.switchAccountAndRefresh(
        apiKey: account.apiKey,
        accountId: account.id!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // 监听账户切换 → 自动刷新余额
    final ap = context.watch<AccountProvider>();
    final bp = context.watch<BalanceProvider>();

    // 检测账户是否已切换（currentAccountId 不匹配时刷新）
    if (ap.currentAccount != null && !bp.loading) {
      final currentId = ap.currentAccount!.id;
      if (currentId != null && currentId != bp.currentAccountId) {
        // 延迟到 build 完成后执行刷新
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _switchAccount(context, ap);
        });
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: AccountSwitcher(
          accountProvider: ap,
          onManageAccounts: () => _openAccountsPage(context),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: bp.loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed: bp.loading ? null : () => _refreshBalance(context),
            tooltip: '刷新',
          ),
        ],
      ),
      body: _buildBody(context, theme, bp, ap),
      floatingActionButton: ap.accounts.length > 1
          ? null
          : FloatingActionButton.small(
              onPressed: () => _openAccountsPage(context),
              tooltip: '管理账户',
              child: const Icon(Icons.settings),
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    BalanceProvider bp,
    AccountProvider ap,
  ) {
    // 无余额数据且无缓存
    if (bp.balance == null && bp.cachedBalance == null && !bp.loading) {
      return _buildEmptyState(context, theme, bp, ap);
    }

    // 加载中且无上次数据
    if (bp.loading && bp.cachedBalance == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // 有错误且无缓存
    if (bp.error != null && bp.cachedBalance == null) {
      return _buildErrorState(context, theme, bp, ap);
    }

    // 正常展示（优先实时数据，降级到缓存）
    final data = bp.balance ?? bp.cachedBalance!;
    return RefreshIndicator(
      onRefresh: () async {
        final ak = ap.currentApiKey;
        final aid = ap.currentAccount?.id;
        if (ak != null && aid != null) {
          await bp.fetchBalance(apiKey: ak, accountId: aid);
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        children: [
          if (bp.balance == null && bp.cachedBalance != null)
            _buildBanner(
              theme: theme,
              icon: Icons.cloud_off,
              message: '离线数据 — 网络不可用',
            ),
          for (final info in data.balanceInfos)
            Padding(
              padding: const EdgeInsets.only(bottom: AppConstants.spacingMd),
              child: BalanceCard(
                totalBalance: info.totalBalance,
                grantedBalance: info.grantedBalance,
                toppedUpBalance: info.toppedUpBalance,
                isAvailable: data.isAvailable,
              ),
            ),
          if (bp.error != null)
            _buildBanner(
              theme: theme,
              icon: Icons.warning_amber_rounded,
              message: bp.error!,
            ),
          if (!bp.loading && bp.balance != null)
            Padding(
              padding: const EdgeInsets.only(top: AppConstants.spacingSm),
              child: Center(
                child: Text(
                  '余额每 ${AppConstants.autoRefreshInterval.inMinutes} 分钟自动刷新',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBanner({
    required ThemeData theme,
    required IconData icon,
    required String message,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
      child: Card(
        color: theme.colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spacingSm),
          child: Row(
            children: [
              Icon(icon, size: 16, color: theme.colorScheme.onErrorContainer),
              const SizedBox(width: AppConstants.spacingXs),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: AppConstants.fontSizeSm,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme, BalanceProvider bp, AccountProvider ap) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_outlined,
                size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: AppConstants.spacingMd),
            Text('点击刷新开始查询余额', style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppConstants.spacingMd),
            FilledButton.icon(
              onPressed: () => _refreshBalance(context),
              icon: const Icon(Icons.refresh),
              label: const Text('查询余额'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ThemeData theme, BalanceProvider bp, AccountProvider ap) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: AppConstants.spacingSm),
            Text(bp.error!, textAlign: TextAlign.center),
            const SizedBox(height: AppConstants.spacingMd),
            FilledButton.icon(
              onPressed: () => _refreshBalance(context),
              icon: const Icon(Icons.refresh),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
