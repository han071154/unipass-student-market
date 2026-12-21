import 'package:dio/dio.dart';
import '../models/textbook_model.dart';
import 'api_client.dart';

class AdminService {
  final Dio _dio = ApiClient().dio;

  Future<Map<String, dynamic>> fetchStats() async {
    final res = await _dio.get('/admin/stats');
    return (res.data['data'] as Map<String, dynamic>?) ?? {};
  }

  Future<List<Map<String, dynamic>>> fetchUsers({
    String? q,
    String? role,
    String? accountType,
  }) async {
    final res = await _dio.get('/admin/users', queryParameters: {
      if (q != null && q.isNotEmpty) 'q': q,
      if (role != null && role.isNotEmpty) 'role': role,
      if (accountType != null && accountType.isNotEmpty) 'accountType': accountType,
    });
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> updateUserRole(
    String userId, {
    required String role,
    String? moderatorArea,
  }) async {
    await _dio.patch('/admin/users/$userId/role', data: {
      'role': role,
      if (moderatorArea != null) 'moderator_area': moderatorArea,
    });
  }

  Future<void> toggleUserLock(
    String userId, {
    required bool isLocked,
    String? lockReason,
  }) async {
    await _dio.patch('/admin/users/$userId/lock', data: {
      'is_locked': isLocked,
      if (lockReason != null) 'lock_reason': lockReason,
    });
  }

  Future<List<Map<String, dynamic>>> fetchOrders() async {
    final res = await _dio.get('/admin/orders');
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<TextbookModel>> fetchAllTextbooks({String status = 'all'}) async {
    final res = await _dio.get('/textbooks', queryParameters: {
      'status': status,
      'limit': 80,
    });
    final list = (res.data['data'] as List?) ?? [];
    return list
        .map((e) => TextbookModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteTextbook(String id) async {
    await _dio.delete('/textbooks/$id');
  }

  Future<void> markOrderDisbursed(String orderId, {String? txCode}) async {
    await _dio.patch('/admin/orders/$orderId/disburse', data: {
      if (txCode != null && txCode.isNotEmpty) 'payout_tx_code': txCode,
    });
  }

  Future<void> remindSellerBank(String orderId) async {
    await _dio.post('/admin/orders/$orderId/remind-bank');
  }

  Future<List<Map<String, dynamic>>> fetchBanRecommendations() async {
    final res = await _dio.get('/admin/ban-recommendations');
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> resolveBanRecommendation(
    String reportId, {
    required String action,
    String? note,
  }) async {
    await _dio.patch('/admin/ban-recommendations/$reportId/resolve', data: {
      'action': action,
      if (note != null && note.isNotEmpty) 'note': note,
    });
  }
}
