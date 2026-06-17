import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/constants.dart';
import '../providers/account_provider.dart';

/// 账户管理页 — 列表/新增/编辑/删除
class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('管理账户')),
      body: Consumer<AccountProvider>(
        builder: (context, provider, _) {
          if (provider.accounts.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.account_balance_wallet_outlined,
                      size: 64, color: theme.colorScheme.outline),
                  const SizedBox(height: AppConstants.spacingSm),
                  const Text('暂无账户，点击右下角添加'),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppConstants.spacingSm),
            itemCount: provider.accounts.length,
            itemBuilder: (context, index) {
              final account = provider.accounts[index];
              final isCurrent = account == provider.currentAccount;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(account.name[0].toUpperCase()),
                  ),
                  title: Text(account.name),
                  subtitle: Text(
                    account.apiKey.length > 16
                        ? '${account.apiKey.substring(0, 8)}...${account.apiKey.substring(account.apiKey.length - 4)}'
                        : account.apiKey,
                  ),
                  trailing: isCurrent
                      ? Chip(
                          label: Text('当前',
                              style: TextStyle(
                                  fontSize: AppConstants.fontSizeSm,
                                  color: theme.colorScheme.primary)),
                        )
                      : null,
                  onTap: () {
                    provider.switchAccount(account);
                    Navigator.of(context).pop();
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
