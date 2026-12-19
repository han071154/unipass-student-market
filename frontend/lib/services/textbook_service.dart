import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../models/textbook_model.dart';
import 'api_client.dart';

class TextbookService {
  final Dio _dio = ApiClient().dio;

  Future<List<TextbookModel>> fetchTextbooks({
    String? q,
    String? category,
    String? faculty,
    String? university,
    String? area,
    String? accountType,
    bool verifiedOnly = false,
    int? minPrice,
    int? maxPrice,
    int? minCondition,
    String status = 'available',
    String sort = 'newest',
  }) async {
    final queryParams = <String, dynamic>{
      'sort': sort,
      'status': status,
      if (q != null && q.isNotEmpty) 'q': q,
      if (category != null && category.isNotEmpty) 'category': category,
      if (faculty != null && faculty.isNotEmpty) 'faculty': faculty,
      if (university != null && university.isNotEmpty) 'university': university,
      if (area != null && area.isNotEmpty) 'area': area,
      if (accountType != null && accountType.isNotEmpty) 'accountType': accountType,
      if (verifiedOnly) 'verifiedOnly': 'true',
      if (minPrice != null) 'minPrice': minPrice,
      if (maxPrice != null) 'maxPrice': maxPrice,
      if (minCondition != null) 'minCondition': minCondition,
    };

    final res = await _dio.get('/textbooks', queryParameters: queryParams);
    final list = (res.data['data'] as List?) ?? [];
    return list
        .map((e) => TextbookModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<TextbookModel>> fetchMyPosts() async {
    final res = await _dio.get('/textbooks/my/posts');
    final list = (res.data['data'] as List?) ?? [];
    return list
        .map((e) => TextbookModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<TextbookModel> fetchTextbookDetail(String id) async {
    final res = await _dio.get('/textbooks/$id');
    return TextbookModel.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  Future<({TextbookModel book, String message})> createTextbook({
    required String title,
    String? author,
    String? subject,
    String? faculty,
    String? university,
    String? area,
    required String category,
    String listingType = 'sell',
    String? exchangeTarget,
    required int conditionPercent,
    required String conditionLabel,
    required int price,
    int? originalPrice,
    String? description,
    String? campusLocation,
    List<XFile> images = const [],
  }) async {
    final formData = FormData.fromMap({
      'title': title,
      if (author != null && author.isNotEmpty) 'author': author,
      if (subject != null && subject.isNotEmpty) 'subject': subject,
      if (faculty != null && faculty.isNotEmpty) 'faculty': faculty,
      if (university != null && university.isNotEmpty) 'university': university,
      if (area != null && area.isNotEmpty) 'area': area,
      'category': category,
      'listing_type': listingType,
      if (exchangeTarget != null && exchangeTarget.isNotEmpty)
        'exchange_target': exchangeTarget,
      'condition_percent': conditionPercent,
      'condition_label': conditionLabel,
      'price': price,
      if (originalPrice != null) 'original_price': originalPrice,
      if (description != null && description.isNotEmpty)
        'description': description,
      if (campusLocation != null && campusLocation.isNotEmpty)
        'campus_location': campusLocation,
    });

    for (final img in images) {
      final bytes = await img.readAsBytes();
      formData.files.add(
        MapEntry(
          'images',
          MultipartFile.fromBytes(bytes, filename: img.name),
        ),
      );
    }

    final res = await _dio.post('/textbooks', data: formData);
    return (
      book: TextbookModel.fromJson(res.data['data'] as Map<String, dynamic>),
      message: res.data['message']?.toString() ?? 'Đăng bài thành công!',
    );
  }

  Future<TextbookModel> updateTextbook(
    String id, {
    int? price,
    String? status,
  }) async {
    final res = await _dio.put('/textbooks/$id', data: {
      if (price != null) 'price': price,
      if (status != null) 'status': status,
    });
    return TextbookModel.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  Future<void> deleteTextbook(String id) async {
    await _dio.delete('/textbooks/$id');
  }

  Future<void> reportTextbook({
    required String textbookId,
    required String reason,
    String? details,
  }) async {
    await _dio.post('/reports', data: {
      'textbook_id': textbookId,
      'reason': reason,
      if (details != null && details.isNotEmpty) 'details': details,
    });
  }

  Future<Map<String, dynamic>> getAiSuggestion({
    required String title,
    String? subject,
    int? originalPrice,
    int conditionPercent = 85,
    String category = 'textbook',
  }) async {
    final res = await _dio.post('/ai/suggest-post', data: {
      'title': title,
      'subject': subject,
      'original_price': originalPrice,
      'condition_percent': conditionPercent,
      'category': category,
    });
    return (res.data['data'] as Map<String, dynamic>?) ?? {};
  }
}
