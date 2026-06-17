import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:deepseek_monitor/app.dart';
import 'package:deepseek_monitor/providers/account_provider.dart';
import 'package:deepseek_monitor/providers/balance_provider.dart';
import 'package:deepseek_monitor/services/database_service.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await DatabaseService.init();
  });

  testWidgets('App shows welcome screen when no account saved',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => BalanceProvider()),
          ChangeNotifierProvider(create: (_) => AccountProvider()),
        ],
        child: const App(),
      ),
    );

    // 等待异步初始化（数据库加载账户）完成
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await tester.pump();

    expect(find.text('欢迎使用 DeepSeek Monitor'), findsOneWidget);
    expect(find.text('输入 API Key'), findsOneWidget);
  });
}
