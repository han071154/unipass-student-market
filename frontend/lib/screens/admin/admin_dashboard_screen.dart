import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/admin_service.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _service = AdminService();

  int _currentIndex = 0;
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  List<TextbookModel> _books = [];
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _service.fetchStats(),
        _service.fetchAllTextbooks(),
        _service.fetchUsers(),
        _service.fetchOrders(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _books = results[1] as List<TextbookModel>;
        _users = results[2] as List<Map<String, dynamic>>;
        _orders = results[3] as List<Map<String, dynamic>>;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải dữ liệu Admin: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDeleteBook(TextbookModel book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa bài đăng vi phạm?'),
        content: Text('Bạn chắc chắn muốn xóa "${book.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _service.deleteTextbook(book.id);
      _loadAll();
    }
  }

  Future<void> _disburseOrder(String orderId) async {
    try {
      await _service.markOrderDisbursed(orderId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xác nhận giải ngân cho người bán!')),
        );
      }
      _loadAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể giải ngân: $e')),
        );
      }
    }
  }

  Widget _buildHeader() {
    final titles = [
      'Tổng quan hệ thống',
      'Giải ngân PayOS',
      'Kiểm duyệt bài đăng',
      'Quản lý sinh viên',
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        MediaQuery.of(context).padding.top + 14,
        18,
        18,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Color(0x334F46E5),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.admin_panel_settings_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_currentIndex],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'UniPass Admin Control Center',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loadAll,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.18),
            ),
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Làm mới',
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: () => context.read<AuthProvider>().logout(),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.18),
            ),
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            tooltip: 'Đăng xuất',
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(NumberFormat currencyFmt) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Hero Card doanh thu sàn 5%
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F766E), Color(0xFF10B981)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x3310B981),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Doanh thu phí sàn (5%)',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        currencyFmt.format(_stats['total_platform_fee'] ?? 0),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tổng giao dịch: ${currencyFmt.format(_stats['total_gmv'] ?? 0)}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.32,
            children: [
              _statCard(
                'Sinh viên đăng ký',
                '${_stats['total_users'] ?? 0}',
                Icons.people_rounded,
                AppTheme.primaryColor,
              ),
              _statCard(
                'Bài đăng trên chợ',
                '${_stats['total_textbooks'] ?? 0}',
                Icons.menu_book_rounded,
                const Color(0xFF0EA5E9),
              ),
              _statCard(
                'Tổng đơn hàng',
                '${_stats['total_orders'] ?? 0}',
                Icons.receipt_long_rounded,
                AppTheme.accentAmber,
              ),
              _statCard(
                'Đơn chờ giải ngân',
                '${_stats['pending_payouts_count'] ?? 0}',
                Icons.pending_actions_rounded,
                AppTheme.accentRose,
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Đơn hàng gần đây',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          if (_orders.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: Text('Chưa có đơn hàng nào.')),
              ),
            )
          else
            ..._orders.take(10).map((o) {
              final book = o['textbook'] as Map<String, dynamic>?;
              final buyer = o['buyer'] as Map<String, dynamic>?;
              final status = o['order_status']?.toString() ?? 'pending';
              final statusColor = status == 'completed'
                  ? Colors.green
                  : (status == 'cancelled' ? Colors.red : Colors.orange);

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  title: Text(
                    book?['title']?.toString() ?? 'Sản phẩm',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        _statusPill(status.toUpperCase(), statusColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            buyer?['full_name']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: Text(
                    currencyFmt.format(o['amount'] ?? 0),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryColor,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildPayoutsTab(NumberFormat currencyFmt) {
    final payosOrders =
        _orders.where((o) => o['payment_method'] == 'payos').toList();

    if (payosOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.payments_outlined, size: 54, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            const Text('Chưa có đơn thanh toán PayOS nào.'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: payosOrders.length,
      itemBuilder: (_, i) {
        final o = payosOrders[i];
        final book = o['textbook'] as Map<String, dynamic>?;
        final seller = o['seller'] as Map<String, dynamic>?;
        final amount = (o['amount'] as num?)?.toInt() ?? 0;
        final fee = (o['platform_fee'] as num?)?.toInt() ??
            (amount * 0.05).round();
        final payout =
            (o['seller_payout'] as num?)?.toInt() ?? (amount - fee);
        final payoutStatus = o['payout_status']?.toString() ?? 'pending';
        final isCompleted = o['order_status'] == 'completed';
        final bankName = seller?['bank_name']?.toString();
        final accNum = seller?['bank_account_number']?.toString();
        final accName = seller?['bank_account_name']?.toString();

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
                        book?['title']?.toString() ?? 'Đơn PayOS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusPill(
                      payoutStatus == 'disbursed'
                          ? 'Đã giải ngân'
                          : (isCompleted ? 'Chờ giải ngân' : 'Đang giữ hộ'),
                      payoutStatus == 'disbursed'
                          ? Colors.green
                          : (isCompleted ? AppTheme.primaryColor : Colors.orange),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tổng thu',
                              style:
                                  TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(currencyFmt.format(amount),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Phí sàn (5%)',
                              style:
                                  TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(currencyFmt.format(fee),
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.orange.shade800)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Trả người bán',
                              style:
                                  TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(currencyFmt.format(payout),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryColor)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.account_balance_rounded,
                        size: 16, color: AppTheme.primaryColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        (bankName != null && accNum != null)
                            ? '${seller?['full_name'] ?? ''} • $bankName - $accNum ($accName)'
                            : '${seller?['full_name'] ?? ''} • Chưa cập nhật STK',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: (bankName != null)
                              ? const Color(0xFF334155)
                              : Colors.red.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (payoutStatus != 'disbursed' && isCompleted) ...[
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => _disburseOrder(o['id'].toString()),
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Xác nhận đã chuyển tiền'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBooksTab(NumberFormat currencyFmt) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _books.length,
      itemBuilder: (_, i) {
        final b = _books[i];
        final thumb = b.imageUrls.isNotEmpty ? b.imageUrls.first : null;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 52,
                height: 52,
                color: const Color(0xFFEEF2FF),
                child: thumb != null
                    ? CachedNetworkImage(imageUrl: thumb, fit: BoxFit.cover)
                    : const Icon(Icons.menu_book_rounded,
                        color: AppTheme.primaryColor),
              ),
            ),
            title: Text(
              b.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${b.seller?.fullName ?? 'Ẩn danh'} • ${b.displayUniversity}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 3),
                Text(
                  b.isExchange
                      ? 'Trao đổi • ${b.status}'
                      : '${currencyFmt.format(b.price)} • ${b.status}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
              onPressed: () => _confirmDeleteBook(b),
            ),
          ),
        );
      },
    );
  }

  Widget _buildUsersTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: _users.length,
      itemBuilder: (_, i) {
        final u = _users[i];
        final isAdmin = u['role'] == 'admin';
        final name = u['full_name']?.toString() ?? 'Sinh viên';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: CircleAvatar(
              backgroundColor: isAdmin
                  ? Colors.deepPurple.withValues(alpha: 0.14)
                  : AppTheme.primaryColor.withValues(alpha: 0.12),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                style: TextStyle(
                  color: isAdmin ? Colors.deepPurple : AppTheme.primaryColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${u['email'] ?? ''}\n${u['university'] ?? 'Chưa cập nhật trường'}',
              style: const TextStyle(fontSize: 12),
            ),
            isThreeLine: true,
            trailing: _statusPill(
              isAdmin ? 'ADMIN' : 'SINH VIÊN',
              isAdmin ? Colors.deepPurple : AppTheme.primaryColor,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final tabs = [
      _buildOverviewTab(currencyFmt),
      _buildPayoutsTab(currencyFmt),
      _buildBooksTab(currencyFmt),
      _buildUsersTab(),
    ];

    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : tabs[_currentIndex],
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Tổng quan',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Giải ngân',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Bài đăng',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            selectedIcon: Icon(Icons.group_rounded),
            label: 'Người dùng',
          ),
        ],
      ),
    );
  }
}
