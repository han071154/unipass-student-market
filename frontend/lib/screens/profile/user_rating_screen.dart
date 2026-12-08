import 'package:flutter/material.dart';
import '../../services/order_service.dart';
import '../../widgets/rating_stars.dart';

class UserRatingScreen extends StatefulWidget {
  final String userId;

  const UserRatingScreen({super.key, required this.userId});

  @override
  State<UserRatingScreen> createState() => _UserRatingScreenState();
}

class _UserRatingScreenState extends State<UserRatingScreen> {
  final _service = OrderService();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchUserReviews(widget.userId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Độ uy tín người bán')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data ?? {};
          final user = data['user'] as Map<String, dynamic>?;
          final reviews = (data['reviews'] as List?) ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (user != null)
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(user['full_name']?.toString() ?? 'Sinh viên'),
                    subtitle: Text(user['university']?.toString() ?? ''),
                    trailing: RatingStars(
                      rating: (user['rating_avg'] as num?)?.toDouble() ?? 0.0,
                      reviewCount: (user['rating_count'] as num?)?.toInt() ?? 0,
                      size: 18,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'Nhận xét từ người mua',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (reviews.isEmpty)
                const Text('Chưa có đánh giá nào.')
              else
                ...reviews.map((r) {
                  final rev = r as Map<String, dynamic>;
                  final reviewer = rev['reviewer'] as Map<String, dynamic>?;
                  return Card(
                    child: ListTile(
                      title: Text(reviewer?['full_name']?.toString() ?? 'Ẩn danh'),
                      subtitle: Text(rev['comment']?.toString() ?? ''),
                      trailing: RatingStars(
                        rating: (rev['rating'] as num?)?.toDouble() ?? 5.0,
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
