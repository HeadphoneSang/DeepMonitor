import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/constants.dart';
import '../providers/account_provider.dart';

/// 账户管理页 — 列表/新增/编辑/删除
class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  void _addAccount(BuildContext context) {
    final nameController = TextEditingController();
    final keyController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('添加账户'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: '账户别名',
                  hintText: '例如：主账户',
                ),
                maxLength: AppConstants.maxAliasLength,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? '请输入别名' : null,
              ),
              const SizedBox(height: AppConstants.spacingSm),
              TextFormField(
                controller: keyController,
                decoration: const InputDecoration(
                  labelText: 'API Key',
                  hintText: 'sk-xxxxxxxxxxxxxxxx',
                ),
                obscureText: true,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? '请输入 API Key' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await context.read<AccountProvider>().addAccount(
                    nameController.text.trim(),
                    keyController.text.trim(),
                  );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('添加'),
          ),
        ],
      ),
    );
  }

  void _editName(BuildContext context, AccountProvider provider, int id,
      String currentName) {
    final controller = TextEditingController(text: currentName);
    final formKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('修改别名'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            decoration: const InputDecoration(labelText: '账户别名'),
            maxLength: AppConstants.maxAliasLength,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? '请输入别名' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              await provider.updateAccountName(id, controller.text.trim());
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, AccountProvider provider,
      AccountModel account) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除账户'),
        content: Text('确定要删除「${account.name}」吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () async {
              await provider.removeAccount(account.id!);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('管理账户')),
      body: Consumer<AccountProvider>(
        builder: (context, provider, _) {
          if (provider.accounts.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.account_balance_wallet_outlined,
                        size: 64, color: theme.colorScheme.outline),
                    const SizedBox(height: AppConstants.spacingMd),
                    const Text('暂无账户'),
                    const SizedBox(height: AppConstants.spacingMd),
                    FilledButton.icon(
                      onPressed: () => _addAccount(context),
                      icon: const Icon(Icons.add),
                      label: const Text('添加账户'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacingSm,
              vertical: AppConstants.spacingXs,
            ),
            itemCount: provider.accounts.length,
            itemBuilder: (context, index) {
              final account = provider.accounts[index];
              final isCurrent = account == provider.currentAccount;
              return Dismissible(
                key: ValueKey(account.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) async {
                  _confirmDelete(context, provider, account);
                  return false;
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: AppConstants.spacingMd),
                  color: theme.colorScheme.error,
                  child: Icon(Icons.delete,
                      color: theme.colorScheme.onError),
                ),
                child: Card(
                  margin: const EdgeInsets.symmetric(
                    vertical: AppConstants.spacingXs,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCurrent
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerHighest,
                      child: Text(
                        account.name[0].toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isCurrent
                              ? theme.colorScheme.onPrimaryContainer
                              : null,
                        ),
                      ),
                    ),
                    title: Text(account.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _maskApiKey(account.apiKey),
                          style: TextStyle(
                            fontSize: AppConstants.fontSizeSm,
                            fontFamily: 'monospace',
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (account.lastCheckedAt != null)
                          Text(
                            '最后检查: ${_formatTime(account.lastCheckedAt!)}',
                            style: TextStyle(
                              fontSize: AppConstants.fontSizeSm,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isCurrent)
                          Chip(
                            label: Text(
                              '当前',
                              style: TextStyle(
                                fontSize: AppConstants.fontSizeSm,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _editName(
                            context,
                            provider,
                            account.id!,
                            account.name,
                          ),
                          tooltip: '修改别名',
                        ),
                      ],
                    ),
                    onTap: isCurrent
                        ? null
                        : () {
                            provider.switchAccount(account);
                            Navigator.of(context).pop();
                          },
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addAccount(context),
        tooltip: '添加账户',
        child: const Icon(Icons.add),
      ),
    );
  }

  String _maskApiKey(String key) {
    if (key.length <= 12) return '***${key.substring(key.length - 4)}';
    return '${key.substring(0, 4)}...${key.substring(key.length - 4)}';
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
    if (diff.inHours < 24) return '${diff.inHours} 小时前';
    return '${diff.inDays} 天前';
  }
}
