import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/textbook_provider.dart';
import '../../services/chat_realtime_service.dart';
import '../../services/order_service.dart';
import '../../widgets/rating_stars.dart';
import '../auth/login_screen.dart';
import '../chat/chat_room_screen.dart';
import '../profile/user_rating_screen.dart';

class BookDetailScreen extends StatefulWidget {
  final TextbookModel textbook;

  const BookDetailScreen({super.key, required this.textbook});

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  final _orderService = OrderService();
  bool _isOrdering = false;

  void _openZoomViewer(List<String> urls, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: PageView.builder(
            controller: PageController(initialPage: initialIndex),
            itemCount: urls.length,
            itemBuilder: (_, i) => InteractiveViewer(
              child: Center(
                child: CachedNetworkImage(imageUrl: urls[i]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _placeOrder(String paymentMethod) async {
    setState(() => _isOrdering = true);
    try {
      final order = await _orderService.createOrder(
        textbookId: widget.textbook.id,
        paymentMethod: paymentMethod,
        meetupLocation: widget.textbook.campusLocation,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chốt đơn thành công!')),
      );

      if (paymentMethod == 'payos' &&
          order.checkoutUrl != null &&
          order.checkoutUrl!.startsWith('http')) {
        final uri = Uri.parse(order.checkoutUrl!);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chốt đơn: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isOrdering = false);
    }
  }

  void _openOrderDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Chọn phương thức chốt đơn',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              icon: const Icon(Icons.handshake_outlined),
              label: const Text('Giao dịch trực tiếp tại trường (COD)'),
              onPressed: () {
                Navigator.pop(ctx);
                _placeOrder('cod');
              },
            ),
            if (!widget.textbook.isExchange) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.qr_code_2_rounded),
                label: const Text('Chuyển khoản QR tự động (PayOS)'),
                onPressed: () {
                  Navigator.pop(ctx);
                  _placeOrder('payos');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.textbook;
    final currentUser = context.watch<AuthProvider>().user;
    final bookProvider = context.watch<TextbookProvider>();
    final isFav = bookProvider.isFavorite(book.id);
    final currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final isOwner = currentUser?.id == book.sellerId;

    final statusLabel = book.status == 'available'
        ? 'Còn hàng'
        : (book.status == 'reserved' ? 'Đang giữ chỗ' : 'Đã bán');
    final statusColor =
        book.status == 'available' ? Colors.green : Colors.orange;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết sản phẩm'),
        actions: [
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? Colors.red : null,
            ),
            tooltip: 'Lưu tin yêu thích',
            onPressed: () => bookProvider.toggleFavorite(book.id),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 270,
              width: double.infinity,
              child: book.imageUrls.isNotEmpty
                  ? PageView.builder(
                      itemCount: book.imageUrls.length,
                      itemBuilder: (_, i) => GestureDetector(
                        onTap: () => _openZoomViewer(book.imageUrls, i),
                        child: CachedNetworkImage(
                          imageUrl: book.imageUrls[i],
                          fit: BoxFit.cover,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.menu_book_rounded, size: 72),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor.shade700,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Chip(
                        label: Text('Độ mới ${book.conditionPercent}%'),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    book.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (book.isExchange)
                    Text(
                      'Trao đổi: ${book.exchangeTarget ?? 'Thương lượng'}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange.shade800,
                      ),
                    )
                  else
                    Text(
                      currencyFmt.format(book.price),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(book.displayUniversity)),
                      if (book.subject != null && book.subject!.isNotEmpty)
                        Chip(label: Text('Môn: ${book.subject}')),
                      if (book.faculty != null && book.faculty!.isNotEmpty)
                        Chip(label: Text('Khoa: ${book.faculty}')),
                      if (book.campusLocation != null &&
                          book.campusLocation!.isNotEmpty)
                        Chip(label: Text('Hẹn gặp: ${book.campusLocation}')),
                    ],
                  ),
                  const Divider(height: 28),
                  if (book.seller != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(book.seller!.fullName),
                      subtitle: Row(
                        children: [
                          RatingStars(
                            rating: book.seller!.ratingAvg,
                            reviewCount: book.seller!.ratingCount,
                          ),
                          if (book.seller!.university != null) ...[
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                book.seller!.university!,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                UserRatingScreen(userId: book.seller!.id),
                          ),
                        );
                      },
                    ),
                  const Divider(height: 24),
                  const Text(
                    'Mô tả chi tiết',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.description?.isNotEmpty == true
                        ? book.description!
                        : 'Người bán chưa thêm mô tả chi tiết.',
                    style: const TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isOwner
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Nhắn tin'),
                        onPressed: () async {
                          if (currentUser == null) {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            );
                            return;
                          }
                          final roomId = ChatRealtimeService.buildRoomId(
                            currentUser.id,
                            book.sellerId,
                            textbookId: book.id,
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatRoomScreen(
                                roomId: roomId,
                                peerId: book.sellerId,
                                peerName:
                                    book.seller?.fullName ?? 'Người bán',
                                textbook: book,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed:
                            (book.status == 'available' && !_isOrdering)
                                ? () async {
                                    if (currentUser == null) {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => const LoginScreen(),
                                        ),
                                      );
                                      return;
                                    }
                                    _openOrderDialog();
                                  }
                                : null,
                        child: Text(
                          book.status == 'available'
                              ? 'Chốt đơn'
                              : statusLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
