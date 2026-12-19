import 'package:dio/dio.dart';
import '../models/textbook_model.dart';
import 'api_client.dart';

class ModeratorService {
  final Dio _dio = ApiClient().dio;

  Future<Map<String, dynamic>> fetchStats() async {
    final res = await _dio.get('/moderator/stats');
    return (res.data['data'] as Map<String, dynamic>?) ?? {};
  }

  Future<List<TextbookModel>> fetchPendingPosts() async {
    final res = await _dio.get('/moderator/posts/pending');
    final list = (res.data['data'] as List?) ?? [];
    return list
        .map((e) => TextbookModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> approvePost(String id) async {
    await _dio.patch('/moderator/posts/$id/approve');
  }

  Future<void> rejectPost(String id, String reason) async {
    await _dio.patch('/moderator/posts/$id/reject', data: {'reason': reason});
  }

  Future<List<Map<String, dynamic>>> fetchReports() async {
    final res = await _dio.get('/moderator/reports');
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> resolveReport(
    String id, {
    required String action,
    String? note,
  }) async {
    await _dio.patch('/moderator/reports/$id/resolve', data: {
      'action': action,
      if (note != null && note.isNotEmpty) 'note': note,
    });
  }

  Future<List<Map<String, dynamic>>> fetchVerifications() async {
    final res = await _dio.get('/moderator/verifications');
    final list = (res.data['data'] as List?) ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<void> reviewVerification(
    String id, {
    required String action,
    String? reason,
  }) async {
    await _dio.patch('/moderator/verifications/$id/review', data: {
      'action': action,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
  }
}
