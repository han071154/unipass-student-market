import 'package:dio/dio.dart';
import '../models/order_model.dart';
import 'api_client.dart';

class OrderService {
  final Dio _dio = ApiClient().dio;

  Future<OrderModel> createOrder({
    required String textbookId,
    String paymentMethod = 'cod',
    String? meetupLocation,
  }) async {
    final res = await _dio.post('/orders', data: {
      'textbook_id': textbookId,
      'payment_method': paymentMethod,
      if (meetupLocation != null && meetupLocation.isNotEmpty)
        'meetup_location': meetupLocation,
    });
    return OrderModel.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  Future<List<OrderModel>> fetchMyOrders({String role = 'all'}) async {
    final res = await _dio.get('/orders/my', queryParameters: {'role': role});
    final list = (res.data['data'] as List?) ?? [];
    return list
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<({OrderModel order, bool paid, String message})> checkPayment(
      String orderId) async {
    final res = await _dio.patch('/orders/$orderId/check-payment');
    return (
      order: OrderModel.fromJson(res.data['data'] as Map<String, dynamic>),
      paid: res.data['paid'] == true,
      message: res.data['message']?.toString() ?? 'Đã kiểm tra thanh toán.',
    );
  }

  Future<OrderModel> disputeOrder(String orderId, {String? reason}) async {
    final res = await _dio.patch('/orders/$orderId/dispute', data: {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
    return OrderModel.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> confirmReceived(String orderId) async {
    final res = await _dio.patch('/orders/$orderId/confirm-received');
    return OrderModel.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> cancelOrder(String orderId) async {
    final res = await _dio.patch('/orders/$orderId/cancel');
    return OrderModel.fromJson(res.data['data'] as Map<String, dynamic>);
  }

  Future<void> submitReview({
    required String orderId,
    required int rating,
    String? comment,
  }) async {
    await _dio.post('/reviews', data: {
      'order_id': orderId,
      'rating': rating,
      if (comment != null && comment.isNotEmpty) 'comment': comment,
    });
  }

  Future<Map<String, dynamic>> fetchUserReviews(String userId) async {
    final res = await _dio.get('/reviews/user/$userId');
    return (res.data['data'] as Map<String, dynamic>?) ?? {};
  }
}
