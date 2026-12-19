import 'package:dio/dio.dart';
import '../models/textbook_model.dart';
import 'api_client.dart';

class AdminService {
  final Dio _dio = ApiClient().dio;

  Future<Map<String, dynamic>> fetchStats() async {
    final res = await _dio.get('/admin/stats');
    return (res.data['data'] as Map<String, dynamic>?) ?? {};
  }

  Future<List<Map<String, dynamic>>> fetchUsers() async {
    final res = await _dio.get('/admin/users');
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> fetchOrders() async {
    final res = await _dio.get('/admin/orders');
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<TextbookModel>> fetchAllTextbooks() async {
    final res = await _dio.get('/textbooks', queryParameters: {
      'status': 'all',
      'limit': 50,
    });
    final list = (res.data['data'] as List?) ?? [];
    return list
        .map((e) => TextbookModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteTextbook(String id) async {
    await _dio.delete('/textbooks/$id');
  }

  Future<void> markOrderDisbursed(String orderId) async {
    await _dio.patch('/admin/orders/$orderId/disburse');
  }
}
