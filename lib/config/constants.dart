/// DeepSeek Monitor 全局常量配置
class AppConstants {
  AppConstants._();

  // ─── API ───
  static const String apiBaseUrl = 'https://api.deepseek.com';
  static const String balanceEndpoint = '/user/balance';
  static const Duration apiTimeout = Duration(seconds: 15);

  // ─── 刷新间隔 ───
  static const Duration autoRefreshInterval = Duration(minutes: 5);

  // ─── 数据库 ───
  static const String databaseName = 'deepseek_monitor.db';
  static const int databaseVersion = 1;

  // ─── 间距 ───
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;

  // ─── 圆角 ───
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;

  // ─── 字号 ───
  static const double fontSizeSm = 12.0;
  static const double fontSizeMd = 14.0;
  static const double fontSizeLg = 18.0;
  static const double fontSizeXl = 24.0;
  static const double fontSizeXxl = 32.0;

  // ─── 账户别名 ───
  static const int maxAliasLength = 16;
}
