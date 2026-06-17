import 'package:flutter/material.dart';
import '../config/constants.dart';

/// 余额展示卡片 — 显示总余额/赠送余额/充值余额
class BalanceCard extends StatelessWidget {
  final String totalBalance;
  final String grantedBalance;
  final String toppedUpBalance;
  final bool isAvailable;

  const BalanceCard({
    super.key,
    required this.totalBalance,
    required this.grantedBalance,
    required this.toppedUpBalance,
    required this.isAvailable,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('总余额', style: theme.textTheme.titleMedium),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingSm,
                    vertical: AppConstants.spacingXs,
                  ),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusSm),
                  ),
                  child: Text(
                    isAvailable ? '可用' : '不可用',
                    style: TextStyle(
                      color: isAvailable ? Colors.green : Colors.red,
                      fontSize: AppConstants.fontSizeSm,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              '\$$totalBalance',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: AppConstants.spacingLg),
            _BalanceRow(label: '赠送余额', amount: grantedBalance),
            const SizedBox(height: AppConstants.spacingSm),
            _BalanceRow(label: '充值余额', amount: toppedUpBalance),
          ],
        ),
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  final String label;
  final String amount;

  const _BalanceRow({required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          '\$$amount',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }
}
