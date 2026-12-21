import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/order_service.dart';
import '../../widgets/status_badge.dart';
import 'bank_info_sheet.dart';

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

  Future<void> _openPayosQr(OrderModel o, NumberFormat fmt) async {
    final url = o.checkoutUrl ?? '';
    final isMock = url.isEmpty || url.contains('mock-payos') || url.contains('localhost');

    if (!isMock) {
      final uri = Uri.parse(url);
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không mở được trình duyệt thanh toán PayOS.')),
        );
      }
      return;
    }

    // Chế độ Mock khi chưa cấu hình khóa PayOS thật trong backend/.env
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Thanh toán QR PayOS (Chờ cấu hình)',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Chưa có khóa PayOS thật trong backend/.env. Hệ thống chỉ chuyển sang Giữ hộ khi webhook PayOS hoặc máy chủ PayOS xác nhận PAID.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.bgLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.qr_code_2_rounded,
                        size: 160,
                        color: AppTheme.textPrimary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        fmt.format(o.amount),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.mintDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Nội dung: UNIPASS ${o.id.substring(0, 6).toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Đóng'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          final result = await _service.checkPayment(o.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(result.message)),
                            );
                          }
                          _reload();
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Lỗi kiểm tra: $e')),
                            );
                          }
                        }
                      },
                      child: const Text('Kiểm tra thanh toán'),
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

  Future<void> _showReviewDialog(String orderId) async {
    int selectedRating = 5;
    final commentCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Đánh giá giao dịch'),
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
                      color: AppTheme.accentAmber,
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
                try {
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
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Không gửi được: $e')),
                    );
                  }
                }
              },
              child: const Text('Gửi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(OrderModel o, bool isBuyer, NumberFormat fmt) {
    final isPayos = o.paymentMethod == 'payos';
    final isPendingPayment =
        isPayos && (o.orderStatus == 'pending_payment' || (o.orderStatus == 'pending' && o.paymentStatus != 'paid'));
    final isPaidEscrow =
        isPayos && o.orderStatus == 'paid_escrow';
    final isWaitingPayout =
        isPayos && o.orderStatus == 'waiting_payout';
    final isCompleted = o.orderStatus == 'completed';
    final isCancelled = o.orderStatus == 'cancelled';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    o.textbookTitle ?? 'Sản phẩm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(code: o.orderStatus, isOrder: true),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tổng tiền: ${fmt.format(o.amount)}  •  ${isPayos ? "PayOS QR" : "COD gặp mặt"}',
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            if (isBuyer && o.sellerName != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('Người bán: ${o.sellerName}',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppTheme.textSecondary)),
              ),
            if (!isBuyer && o.buyerName != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('Người mua: ${o.buyerName}',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppTheme.textSecondary)),
              ),

            // Cảnh báo đỏ cho người bán nếu chưa có STK khi có đơn PayOS
            if (!isBuyer && isPayos && !isCancelled && !o.sellerHasBank) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () => showBankInfoSheet(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 18, color: Color(0xFFB91C1C)),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Bạn chưa cập nhật STK ngân hàng! Bấm để thêm ngay.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB91C1C),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Escrow Banner CHỈ hiển thị khi đã paid_escrow hoặc waiting_payout
            if (isPaidEscrow || isWaitingPayout) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isPaidEscrow
                      ? 'Sàn đang giữ hộ ${fmt.format(o.amount)} (Phí sàn 5%: ${fmt.format(o.platformFee)}, Người bán thực nhận: ${fmt.format(o.sellerPayout)})'
                      : 'Người mua đã nhận hàng. Đang chờ Admin giải ngân ${fmt.format(o.sellerPayout)} cho người bán.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF0369A1),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            if (isCompleted && isPayos && o.payoutTxCode != null && o.payoutTxCode!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Đã giải ngân • Mã GD: ${o.payoutTxCode}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.userPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: 12),
            // Các nút hành động theo đúng 5 trạng thái
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (isBuyer && isPendingPayment) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                    ),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: const Text('Mở mã QR PayOS'),
                    onPressed: () => _openPayosQr(o, fmt),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: const Text('Kiểm tra thanh toán'),
                    onPressed: () async {
                      try {
                        final result = await _service.checkPayment(o.id);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(result.message)),
                          );
                        }
                        _reload();
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Lỗi: $e')),
                          );
                        }
                      }
                    },
                  ),
                  TextButton(
                    onPressed: () async {
                      await _service.cancelOrder(o.id);
                      _reload();
                    },
                    child: const Text('Hủy đơn',
                        style: TextStyle(color: AppTheme.accentRose)),
                  ),
                ],

                // Nút "Đã nhận hàng" & "Khiếu nại" CHỈ hiện khi paid_escrow (PayOS) hoặc confirmed (COD)
                if (isBuyer && (isPaidEscrow || (!isPayos && (o.orderStatus == 'confirmed' || o.orderStatus == 'pending')))) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: const Text('Đã nhận hàng'),
                    onPressed: () async {
                      await _service.confirmReceived(o.id);
                      _reload();
                    },
                  ),
                  if (isPayos && isPaidEscrow)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        foregroundColor: AppTheme.statusDangerFg,
                      ),
                      icon: const Icon(Icons.report_problem_outlined, size: 18),
                      label: const Text('Khiếu nại'),
                      onPressed: () async {
                        await _service.disputeOrder(o.id,
                            reason: 'Chưa nhận được hàng hoặc hàng không đúng mô tả');
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Đã gửi khiếu nại. Sàn tạm giữ tiền để Admin xử lý.'),
                            ),
                          );
                        }
                        _reload();
                      },
                    ),
                ],

                // Mở khóa đánh giá cho cả 2 bên sau khi completed
                if (isCompleted)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                    icon: const Icon(Icons.star_outline_rounded, size: 18),
                    label: Text(
                      isBuyer ? 'Đánh giá người bán' : 'Đánh giá người mua',
                    ),
                    onPressed: () => _showReviewDialog(o.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<OrderModel> list, bool isBuyer, NumberFormat fmt) {
    if (list.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có đơn hàng nào trong mục này.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: list.length,
        itemBuilder: (_, i) => _buildOrderCard(list[i], isBuyer, fmt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthProvider>().user?.id;
    final fmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Đơn hàng của tôi'),
          bottom: const TabBar(
            indicatorColor: AppTheme.userPrimary,
            labelColor: AppTheme.userPrimary,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs: [
              Tab(text: 'Đơn mua'),
              Tab(text: 'Đơn bán'),
            ],
          ),
        ),
        body: FutureBuilder<List<OrderModel>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snap.data ?? [];
            final buyOrders = all.where((o) => o.buyerId == userId).toList();
            final sellOrders = all.where((o) => o.sellerId == userId).toList();

            return TabBarView(
              children: [
                _buildList(buyOrders, true, fmt),
                _buildList(sellOrders, false, fmt),
              ],
            );
          },
        ),
      ),
    );
  }
}
