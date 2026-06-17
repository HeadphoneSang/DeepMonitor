import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/constants.dart';
import '../providers/account_provider.dart';
import '../providers/balance_provider.dart';
import '../widgets/balance_card.dart';
import 'accounts_page.dart';

/// 主页 — 余额展示 + 刷新 + 账户切换
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Consumer<AccountProvider>(
          builder: (context, ap, _) => Text(
            ap.currentAccount?.name ?? 'DeepSeek Monitor',
          ),
        ),
        centerTitle: true,
        actions: [
          Consumer<BalanceProvider>(
            builder: (context, bp, _) => IconButton(
              icon: bp.loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              onPressed: bp.loading
                  ? null
                  : () {
                      final ak = context.read<AccountProvider>().currentApiKey;
                      final aid = context.read<AccountProvider>().currentAccount?.id;
                      if (ak != null) {
                        bp.fetchBalance(apiKey: ak, accountId: aid);
                      }
                    },
              tooltip: '刷新',
            ),
          ),
        ],
      ),
      body: Consumer2<BalanceProvider, AccountProvider>(
        builder: (context, bp, ap, _) {
          // 无余额数据且无缓存
          if (bp.balance == null && bp.cachedBalance == null && !bp.loading) {
            return _buildEmptyState(theme, bp, ap);
          }

          // 加载中且无上次数据
          if (bp.loading && bp.cachedBalance == null) {
            return const Center(child: CircularProgressIndicator());
          }

          // 有错误且无缓存
          if (bp.error != null && bp.cachedBalance == null) {
            return _buildErrorState(theme, bp, ap);
          }

          // 正常展示（优先实时数据，降级到缓存）
          final data = bp.balance ?? bp.cachedBalance!;
          return RefreshIndicator(
            onRefresh: () async {
              final ak = ap.currentApiKey;
              final aid = ap.currentAccount?.id;
              if (ak != null) {
                await bp.fetchBalance(apiKey: ak, accountId: aid);
              }
            },
            child: ListView(
              padding: const EdgeInsets.all(AppConstants.spacingMd),
              children: [
                // 缓存提示
                if (bp.balance == null && bp.cachedBalance != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                    child: Card(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingSm),
                        child: Row(
                          children: [
                            Icon(Icons.cloud_off,
                                size: 16, color: theme.colorScheme.onErrorContainer),
                            const SizedBox(width: AppConstants.spacingXs),
                            Text(
                              '离线数据 — 网络不可用',
                              style: TextStyle(
                                fontSize: AppConstants.fontSizeSm,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 余额卡片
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

                // 错误横幅（有缓存时只显示横幅不遮挡数据）
                if (bp.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                    child: Card(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spacingSm),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 16, color: theme.colorScheme.onErrorContainer),
                            const SizedBox(width: AppConstants.spacingXs),
                            Expanded(
                              child: Text(
                                bp.error!,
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
                  ),

                // 最后更新时间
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
        },
      ),
      floatingActionButton: Consumer<AccountProvider>(
        builder: (context, ap, _) {
          if (ap.accounts.length > 1) return const SizedBox.shrink();
          return FloatingActionButton.small(
            onPressed: () => _openAccountsPage(context),
            tooltip: '管理账户',
            child: const Icon(Icons.swap_horiz),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, BalanceProvider bp, AccountProvider ap) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_outlined,
                size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              '点击刷新开始查询余额',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: AppConstants.spacingMd),
            FilledButton.icon(
              onPressed: () {
                final ak = ap.currentApiKey;
                final aid = ap.currentAccount?.id;
                if (ak != null) {
                  bp.fetchBalance(apiKey: ak, accountId: aid);
                }
              },
              icon: const Icon(Icons.refresh),
              label: const Text('查询余额'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme, BalanceProvider bp, AccountProvider ap) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 48, color: theme.colorScheme.error),
            const SizedBox(height: AppConstants.spacingSm),
            Text(bp.error!, textAlign: TextAlign.center),
            const SizedBox(height: AppConstants.spacingMd),
            FilledButton.icon(
              onPressed: () {
                final ak = ap.currentApiKey;
                final aid = ap.currentAccount?.id;
                if (ak != null) {
                  bp.fetchBalance(apiKey: ak, accountId: aid);
                }
              },
              icon: const Icon(Icons.refresh),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAccountsPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AccountsPage()),
    );
  }
}
