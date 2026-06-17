import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../config/constants.dart';
import '../models/balance_model.dart';

/// DeepSeek API 调用服务
class ApiService {
  final http.Client _client;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// 查询账户余额
  Future<BalanceModel> fetchBalance(String apiKey) async {
    final uri = Uri.parse('${AppConstants.apiBaseUrl}${AppConstants.balanceEndpoint}');
    final response = await _client
        .get(uri, headers: {
          'Authorization': 'Bearer $apiKey',
          'Accept': 'application/json',
        })
        .timeout(AppConstants.apiTimeout);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return BalanceModel.fromJson(json);
    }

    throw ApiException(response.statusCode, response.body);
  }

  void dispose() {
    _client.close();
  }
}

/// API 异常
class ApiException implements Exception {
  final int statusCode;
  final String body;

  const ApiException(this.statusCode, this.body);

  String get userMessage {
    switch (statusCode) {
      case 401:
        return 'API Key 无效，请检查后重试';
      case 403:
        return '权限不足，无法访问';
      case 429:
        return '请求过于频繁，请稍后重试';
      case 500:
        return 'DeepSeek 服务器内部错误，请稍后重试';
      default:
        return '请求失败 ($statusCode)';
    }
  }

  @override
  String toString() => 'ApiException($statusCode): $body';
}
