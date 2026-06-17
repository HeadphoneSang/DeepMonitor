import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../providers/account_provider.dart';

/// 多账户切换下拉组件（嵌入 AppBar）
class AccountSwitcher extends StatelessWidget {
  final AccountProvider accountProvider;
  final VoidCallback? onManageAccounts;

  const AccountSwitcher({
    super.key,
    required this.accountProvider,
    this.onManageAccounts,
  });

  @override
  Widget build(BuildContext context) {
    if (accountProvider.accounts.isEmpty) {
      return const Text('DeepSeek Monitor');
    }

    // 只有一个账户时直接显示名称，不可点击
    if (accountProvider.accounts.length == 1) {
      return Text(
        accountProvider.currentAccount?.name ?? 'DeepSeek Monitor',
        style: Theme.of(context).textTheme.titleMedium,
      );
    }

    return GestureDetector(
      onTap: () => _showMenu(context),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            accountProvider.currentAccount?.name ?? '',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(width: 4),
          Icon(Icons.arrow_drop_down,
              size: 20, color: Theme.of(context).colorScheme.primary),
        ],
      ),
    );
  }

  void _showMenu(BuildContext context) {
    final accounts = accountProvider.accounts;
    final current = accountProvider.currentAccount;

    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(100, 80, 100, 0),
      items: [
        ...accounts.map((account) => PopupMenuItem<String>(
              value: 'account:${account.id}',
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          account.name,
                          style: TextStyle(
                            fontWeight: account == current
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        if (account == current)
                          Text(
                            '当前',
                            style: TextStyle(
                              fontSize: AppConstants.fontSizeSm,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (account == current)
                    Icon(Icons.check, size: 18,
                        color: Theme.of(context).colorScheme.primary),
                ],
              ),
            )),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: '__manage__',
          child: Row(
            children: [
              Icon(Icons.settings, size: 18),
              SizedBox(width: 8),
              Text('管理账户'),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == null) return;
      if (value == '__manage__') {
        onManageAccounts?.call();
        return;
      }
      final id = int.tryParse(value.replaceFirst('account:', ''));
      if (id == null) return;
      final selected = accounts.where((a) => a.id == id).firstOrNull;
      if (selected != null && selected != current) {
        accountProvider.switchAccount(selected);
      }
    });
  }
}
