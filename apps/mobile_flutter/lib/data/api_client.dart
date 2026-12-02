import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'block.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// عميل REST. العنوان يمرر عبر: --dart-define=API_URL=...
class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl ?? const String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8000/api/v1');

  final http.Client _client;
  final String baseUrl;

  Future<List<Block>> blocks({String query = '', String category = ''}) async {
    final uri = Uri.parse('$baseUrl/blocks').replace(queryParameters: {
      'page_size': '100',
      if (query.isNotEmpty) 'q': query,
      if (category.isNotEmpty) 'category': category,
    });
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (res.statusCode != 200) {
        throw ApiException((body['error'] as Map)['message'] as String);
      }
      return (body['items'] as List).map((e) => Block.fromJson(e as Map<String, dynamic>)).toList();
    } on TimeoutException {
      throw ApiException('الاتصال بطيء، حاول مرة أخرى');
    } on http.ClientException {
      throw ApiException('تعذر الاتصال بالخادم');
    } on FormatException {
      throw ApiException('استجابة غير متوقعة من الخادم');
    }
  }
}
