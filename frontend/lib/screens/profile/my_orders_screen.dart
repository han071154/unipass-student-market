import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final _service = OrderService();
  late Future<List<OrderModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyOrders();
  }

  void _reload() {
    setState(() {
      _future = _service.fetchMyOrders();
    });
  }

  Future<void> _showReviewDialog(String orderId) async {
    int selectedRating = 5;
    final commentCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Đánh giá người bán'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= selectedRating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      color: Colors.amber,
                    ),
                    onPressed: () =>
                        setDialogState(() => selectedRating = star),
                  );
                }),
              ),
              TextField(
                controller: commentCtrl,
                decoration: const InputDecoration(
                  hintText: 'Nhận xét của bạn...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _service.submitReview(
                  orderId: orderId,
                  rating: selectedRating,
                  comment: commentCtrl.text,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã gửi đánh giá!')),
                  );
                }
              },
              child: const Text('Gửi'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id;
    final currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      appBar: AppBar(title: const Text('Đơn hàng của tôi')),
      body: FutureBuilder<List<OrderModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return const Center(child: Text('Chưa có đơn hàng nào.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final o = orders[index];
              final isBuyer = o.buyerId == userId;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.textbookTitle ?? 'Sản phẩm #${o.textbookId.substring(0, 6)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Số tiền: ${currencyFmt.format(o.amount)}'),
                      Text(
                        'Trạng thái: ${o.orderStatus} • Thanh toán: ${o.paymentMethod.toUpperCase()} (${o.paymentStatus})',
                      ),
                      if (o.paymentMethod == 'payos') ...[
                        const SizedBox(height: 4),
                        Text(
                          o.payoutStatus == 'disbursed'
                              ? 'Giải ngân: Đã chuyển ${currencyFmt.format(o.sellerPayout)} cho người bán (Phí sàn 5%: ${currencyFmt.format(o.platformFee)})'
                              : (o.orderStatus == 'completed'
                                  ? 'Giải ngân: Chờ Admin chuyển ${currencyFmt.format(o.sellerPayout)} cho người bán'
                                  : 'Tiền đang được Sàn giữ hộ (Escrow)'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: o.payoutStatus == 'disbursed'
                                ? Colors.green.shade700
                                : Colors.indigo.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (isBuyer &&
                              o.paymentMethod == 'payos' &&
                              o.paymentStatus == 'pending' &&
                              o.checkoutUrl != null &&
                              o.checkoutUrl!.startsWith('http'))
                            OutlinedButton(
                              onPressed: () async {
                                final uri = Uri.parse(o.checkoutUrl!);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(uri);
                                }
                              },
                              child: const Text('Mở QR PayOS'),
                            ),
                          if (isBuyer &&
                              o.orderStatus != 'completed' &&
                              o.orderStatus != 'cancelled')
                            ElevatedButton(
                              onPressed: () async {
                                await _service.confirmReceived(o.id);
                                _reload();
                              },
                              child: const Text('Đã nhận sách'),
                            ),
                          if (isBuyer && o.orderStatus == 'completed')
                            OutlinedButton(
                              onPressed: () => _showReviewDialog(o.id),
                              child: const Text('Đánh giá người bán'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
