/// DeepSeek 余额查询响应单个货币余额信息
class BalanceInfo {
  final String currency;
  final String totalBalance;
  final String grantedBalance;
  final String toppedUpBalance;

  const BalanceInfo({
    required this.currency,
    required this.totalBalance,
    required this.grantedBalance,
    required this.toppedUpBalance,
  });

  factory BalanceInfo.fromJson(Map<String, dynamic> json) => BalanceInfo(
        currency: json['currency'] as String? ?? 'USD',
        totalBalance: json['total_balance'] as String? ?? '0.00',
        grantedBalance: json['granted_balance'] as String? ?? '0.00',
        toppedUpBalance: json['topped_up_balance'] as String? ?? '0.00',
      );

  Map<String, dynamic> toJson() => {
        'currency': currency,
        'total_balance': totalBalance,
        'granted_balance': grantedBalance,
        'topped_up_balance': toppedUpBalance,
      };
}

/// DeepSeek 账户余额查询响应模型
class BalanceModel {
  final bool isAvailable;
  final List<BalanceInfo> balanceInfos;

  const BalanceModel({
    required this.isAvailable,
    required this.balanceInfos,
  });

  factory BalanceModel.fromJson(Map<String, dynamic> json) => BalanceModel(
        isAvailable: json['is_available'] as bool? ?? false,
        balanceInfos: (json['balance_infos'] as List<dynamic>?)
                ?.map((e) =>
                    BalanceInfo.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  Map<String, dynamic> toJson() => {
        'is_available': isAvailable,
        'balance_infos': balanceInfos.map((e) => e.toJson()).toList(),
      };
}
