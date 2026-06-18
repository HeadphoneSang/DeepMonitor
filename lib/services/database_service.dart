import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../config/constants.dart';
import '../models/balance_model.dart';

/// sqflite 本地持久化服务（单例）
class DatabaseService {
  static DatabaseService? _instance;
  Database? _database;

  DatabaseService._();

  /// 初始化数据库（必须在使用前调用一次）
  static Future<DatabaseService> init() async {
    if (_instance != null) return _instance!;
    _instance = DatabaseService._();
    _instance!._database = await _instance!._initDatabase();
    return _instance!;
  }

  /// 获取已初始化的实例
  static DatabaseService get instance {
    if (_instance == null) throw StateError('DatabaseService 未初始化，请先调用 DatabaseService.init()');
    return _instance!;
  }

  Database get _db {
    if (_database == null) throw StateError('数据库未打开');
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, AppConstants.databaseName);
    return openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        api_key TEXT NOT NULL,
        created_at TEXT NOT NULL,
        last_checked_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE balance_snapshots (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id INTEGER NOT NULL,
        total_balance TEXT NOT NULL,
        granted_balance TEXT NOT NULL,
        topped_up_balance TEXT NOT NULL,
        is_available INTEGER NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // ───── 账户 CRUD ─────

  /// 添加账户，返回自增 id（api_key 已迁移到 FlutterSecureStorage，不再明文存 SQLite）
  Future<int> saveAccount(String name, String apiKey) async {
    return _db.insert('accounts', {
      'name': name,
      'api_key': '', // 明文列留空，Key 实际存储在 FlutterSecureStorage
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// 清空 api_key 列（迁移到 SecureStorage 后调用）
  Future<void> clearApiKey(int id) async {
    await _db.update(
      'accounts',
      {'api_key': ''},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 获取所有账户
  Future<List<Map<String, dynamic>>> getAllAccounts() async {
    return _db.query('accounts', orderBy: 'id ASC');
  }

  /// 更新账户姓名
  Future<void> updateAccountName(int id, String name) async {
    await _db.update(
      'accounts',
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 更新账户 API Key
  Future<void> updateAccountKey(int id, String name, String apiKey) async {
    await _db.update(
      'accounts',
      {'name': name, 'api_key': apiKey},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 删除账户（级联删除余额快照）
  Future<void> deleteAccount(int id) async {
    await _db.delete('balance_snapshots', where: 'account_id = ?', whereArgs: [id]);
    await _db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  // ───── 余额快照 ─────

  /// 保存余额快照
  Future<void> saveBalanceSnapshot(int accountId, BalanceModel balance) async {
    final now = DateTime.now().toIso8601String();
    final batch = _db.batch();
    for (final info in balance.balanceInfos) {
      batch.insert('balance_snapshots', {
        'account_id': accountId,
        'total_balance': info.totalBalance,
        'granted_balance': info.grantedBalance,
        'topped_up_balance': info.toppedUpBalance,
        'is_available': balance.isAvailable ? 1 : 0,
        'recorded_at': now,
      });
    }
    await batch.commit(noResult: true);

    // 更新账户最后检查时间
    await _db.update(
      'accounts',
      {'last_checked_at': now},
      where: 'id = ?',
      whereArgs: [accountId],
    );
  }

  /// 获取最近一次余额快照
  Future<Map<String, dynamic>?> getLatestSnapshot(int accountId) async {
    final rows = await _db.query(
      'balance_snapshots',
      where: 'account_id = ?',
      whereArgs: [accountId],
      orderBy: 'recorded_at DESC',
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  // ───── 设置 ─────

  Future<String?> getSetting(String key) async {
    final rows = await _db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isNotEmpty ? rows.first['value'] as String? : null;
  }

  Future<void> setSetting(String key, String value) async {
    await _db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 关闭数据库
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
      _instance = null;
    }
  }
}
