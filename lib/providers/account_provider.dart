import 'package:flutter/foundation.dart';
import '../services/database_service.dart';

/// 账户数据模型
class AccountModel {
  final int? id;
  final String name;
  final String apiKey;
  final DateTime createdAt;
  final DateTime? lastCheckedAt;

  const AccountModel({
    this.id,
    required this.name,
    required this.apiKey,
    required this.createdAt,
    this.lastCheckedAt,
  });

  factory AccountModel.fromMap(Map<String, dynamic> map) => AccountModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        apiKey: map['api_key'] as String,
        createdAt: DateTime.parse(map['created_at'] as String),
        lastCheckedAt: map['last_checked_at'] != null
            ? DateTime.tryParse(map['last_checked_at'] as String)
            : null,
      );
}

/// 多账户管理状态
class AccountProvider extends ChangeNotifier {
  final DatabaseService _dbService;
  List<AccountModel> _accounts = [];
  AccountModel? _currentAccount;

  AccountProvider({DatabaseService? dbService})
      : _dbService = dbService ?? DatabaseService.instance;

  List<AccountModel> get accounts => List.unmodifiable(_accounts);
  AccountModel? get currentAccount => _currentAccount;

  /// 从数据库加载所有账户
  Future<void> loadAccounts() async {
    final rows = await _dbService.getAllAccounts();
    _accounts = rows.map((r) => AccountModel.fromMap(r)).toList();
    if (_accounts.isNotEmpty && _currentAccount == null) {
      _currentAccount = _accounts.first;
    }
    notifyListeners();
  }

  /// 添加账户
  Future<void> addAccount(String name, String apiKey) async {
    final id = await _dbService.saveAccount(name, apiKey);
    final account = AccountModel(
      id: id,
      name: name,
      apiKey: apiKey,
      createdAt: DateTime.now(),
    );
    _accounts.add(account);
    _currentAccount ??= account;
    notifyListeners();
  }

  /// 删除账户
  Future<void> removeAccount(int id) async {
    await _dbService.deleteAccount(id);
    _accounts.removeWhere((a) => a.id == id);
    if (_currentAccount?.id == id) {
      _currentAccount = _accounts.isNotEmpty ? _accounts.first : null;
    }
    notifyListeners();
  }

  /// 更新账户别名
  Future<void> updateAccountName(int id, String newName) async {
    final account = _accounts.firstWhere((a) => a.id == id);
    final newAccount = AccountModel(
      id: account.id,
      name: newName,
      apiKey: account.apiKey,
      createdAt: account.createdAt,
      lastCheckedAt: account.lastCheckedAt,
    );
    final index = _accounts.indexOf(account);
    _accounts[index] = newAccount;
    if (_currentAccount?.id == id) _currentAccount = newAccount;
    await _dbService.updateAccountName(id, newName);
    notifyListeners();
  }

  /// 切换账号
  void switchAccount(AccountModel account) {
    _currentAccount = account;
    notifyListeners();
  }

  /// 当前账户的 API Key
  String? get currentApiKey => _currentAccount?.apiKey;
}
