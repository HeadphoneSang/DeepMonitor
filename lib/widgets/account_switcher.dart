import 'package:flutter/material.dart';
import '../config/constants.dart';
import '../providers/account_provider.dart';

/// 多账户切换下拉组件
class AccountSwitcher extends StatelessWidget {
  final AccountProvider accountProvider;
  final String? selectedAccountName;
  final VoidCallback? onManageAccounts;

  const AccountSwitcher({
    super.key,
    required this.accountProvider,
    this.selectedAccountName,
    this.onManageAccounts,
  });

  @override
  Widget build(BuildContext context) {
    if (accountProvider.accounts.isEmpty) {
      return const SizedBox.shrink();
    }

    return PopupMenuButton<String>(
      onSelected: (value) {
        if (value == '__manage__') {
          onManageAccounts?.call();
        } else {
          final account = accountProvider.accounts.firstWhere(
            (a) => a.name == value,
          );
          accountProvider.switchAccount(account);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingMd,
          vertical: AppConstants.spacingSm,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              selectedAccountName ??
                  accountProvider.currentAccount?.name ??
                  '',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(width: AppConstants.spacingXs),
            const Icon(Icons.arrow_drop_down, size: 20),
          ],
        ),
      ),
      itemBuilder: (context) => [
        ...accountProvider.accounts.map(
          (account) => PopupMenuItem<String>(
            value: account.name,
            child: Text(account.name),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: '__manage__',
          child: Text('管理账户'),
        ),
      ],
    );
  }
}
