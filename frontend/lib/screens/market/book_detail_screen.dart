import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/textbook_provider.dart';
import '../../services/chat_realtime_service.dart';
import '../../services/order_service.dart';
import '../../services/textbook_service.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/status_badge.dart';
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
  final _bookService = TextbookService();
  bool _isOrdering = false;

  void _openZoomViewer(List<String> urls, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            shape: const Border(),
          ),
          body: PageView.builder(
            controller: PageController(initialPage: initialIndex),
            itemCount: urls.length,
            itemBuilder: (_, i) => InteractiveViewer(
              child: Center(child: CachedNetworkImage(imageUrl: urls[i])),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openReportSheet() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    const reasons = [
      'Tin rác / Shop quảng cáo công nghiệp',
      'Lừa đảo / Giá ảo',
      'Nội dung không phù hợp',
      'Sản phẩm đã bán nhưng chưa gỡ',
    ];
    String selected = reasons.first;
    final detailCtrl = TextEditingController();

    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Báo cáo tin vi phạm',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ...reasons.map((r) => RadioListTile<String>(
                    value: r,
                    groupValue: selected,
                    contentPadding: EdgeInsets.zero,
                    title: Text(r, style: const TextStyle(fontSize: 14)),
                    activeColor: AppTheme.accentRose,
                    onChanged: (v) => setSheetState(() => selected = v!),
                  )),
              TextField(
                controller: detailCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Mô tả thêm (tuỳ chọn)...',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentRose,
                      ),
                      onPressed: () async {
                        try {
                          await _bookService.reportTextbook(
                            textbookId: widget.textbook.id,
                            reason: selected,
                            details: detailCtrl.text,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Đã gửi báo cáo tới Cộng tác viên kiểm duyệt.'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Lỗi gửi báo cáo: $e')),
                            );
                          }
                        }
                      },
                      child: const Text('Gửi báo cáo'),
                    ),
                  ),
                ],
              ),
            ],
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
        SnackBar(
          content: Text(
            paymentMethod == 'payos'
                ? 'Đã tạo đơn chờ thanh toán PayOS. Vui lòng hoàn tất chuyển khoản!'
                : 'Đặt đơn COD thành công!',
          ),
        ),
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Chọn hình thức chốt đơn',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                icon: const Icon(Icons.handshake_outlined),
                label: const Text('Giao dịch trực tiếp (COD)'),
                onPressed: () {
                  Navigator.pop(ctx);
                  _placeOrder('cod');
                },
              ),
              if (!widget.textbook.isExchange) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.qr_code_2_rounded,
                      color: AppTheme.mintDark),
                  label: const Text('Chuyển khoản QR PayOS (Sàn giữ hộ)'),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _placeOrder('payos');
                  },
                ),
                const SizedBox(height: 10),
                const Text(
                  'Lưu ý: Sàn thu phí dịch vụ 5% khi giải ngân cho người bán. Tiền chỉ được giữ hộ sau khi máy chủ PayOS xác nhận thanh toán thành công.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết sản phẩm'),
        actions: [
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? AppTheme.accentRose : null,
            ),
            tooltip: 'Lưu tin yêu thích',
            onPressed: () => bookProvider.toggleFavorite(book.id),
          ),
          if (!isOwner)
            IconButton(
              icon: const Icon(Icons.flag_outlined),
              tooltip: 'Báo cáo tin vi phạm',
              onPressed: _openReportSheet,
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 290,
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
                      color: const Color(0xFFF1F5F9),
                      child: const Icon(Icons.menu_book_rounded,
                          size: 72, color: AppTheme.textSecondary),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusBadge(code: book.status),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Độ mới ${book.conditionPercent}%',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    book.title,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (book.isExchange)
                    Text(
                      'Trao đổi: ${book.exchangeTarget ?? 'Thương lượng'}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.modPrimary,
                      ),
                    )
                  else
                    Text(
                      currencyFmt.format(book.price),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.userPrimary,
                      ),
                    ),
                  const SizedBox(height: 12),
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
                  const SizedBox(height: 16),
                  if (book.seller != null)
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFD1FAE5),
                          child: Icon(Icons.person, color: Color(0xFF065F46)),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                book.seller!.fullName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                            const SizedBox(width: 6),
                            AccountBadge(
                              accountType: book.seller!.accountType,
                              isVerified: book.seller!.isVerified,
                            ),
                          ],
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: RatingStars(
                            rating: book.seller!.ratingAvg,
                            reviewCount: book.seller!.ratingCount,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  UserRatingScreen(userId: book.seller!.id),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 18),
                  const Text(
                    'Mô tả chi tiết',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    book.description?.isNotEmpty == true
                        ? book.description!
                        : 'Người bán chưa thêm mô tả chi tiết.',
                    style: const TextStyle(
                      height: 1.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: isOwner
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppTheme.borderLight)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.chat_bubble_outline_rounded),
                          label: const Text('Nhắn tin'),
                          onPressed: () async {
                            if (currentUser == null) {
                              await Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen()),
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
                          onPressed: (book.status == 'available' && !_isOrdering)
                              ? () async {
                                  if (currentUser == null) {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => const LoginScreen()),
                                    );
                                    return;
                                  }
                                  _openOrderDialog();
                                }
                              : null,
                          child: Text(
                            book.status == 'available'
                                ? 'Chốt đơn'
                                : StatusBadge.resolve(book.status).label,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
