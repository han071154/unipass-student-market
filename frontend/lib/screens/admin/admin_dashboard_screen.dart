import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/admin_service.dart';
import '../../widgets/status_badge.dart';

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
  List<Map<String, dynamic>> _banRecs = [];

  // Filters
  String _postStatusFilter = 'all';
  String _userSearch = '';
  String? _userRoleFilter;
  String? _userTypeFilter;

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
        _service.fetchAllTextbooks(status: _postStatusFilter),
        _service.fetchUsers(
          q: _userSearch,
          role: _userRoleFilter,
          accountType: _userTypeFilter,
        ),
        _service.fetchOrders(),
        _service.fetchBanRecommendations(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _books = results[1] as List<TextbookModel>;
        _users = results[2] as List<Map<String, dynamic>>;
        _orders = results[3] as List<Map<String, dynamic>>;
        _banRecs = results[4] as List<Map<String, dynamic>>;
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

  Future<void> _disburseDialog(String orderId, int payoutAmount) async {
    final txCtrl = TextEditingController();
    final fmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận đã giải ngân'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Số tiền thực chuyển (95%): ${fmt.format(payoutAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              controller: txCtrl,
              decoration: const InputDecoration(
                labelText: 'Mã giao dịch ngân hàng (tuỳ chọn)',
                hintText: 'VD: FT26353981234',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.adminAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _service.markOrderDisbursed(orderId, txCode: txCtrl.text.trim());
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã xác nhận giải ngân thành công!')),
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
  }

  Future<void> _openUserActionSheet(Map<String, dynamic> u) async {
    final role = u['role']?.toString() ?? 'user';
    final isLocked = u['is_locked'] == true;
    final areaCtrl =
        TextEditingController(text: u['moderator_area']?.toString() ?? '');
    final lockReasonCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              u['full_name']?.toString() ?? 'Tài khoản',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              '${u['email'] ?? ''} • Role hiện tại: $role',
              style: const TextStyle(
                  fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            if (role != 'admin') ...[
              TextField(
                controller: areaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Khu vực / Cụm trường phụ trách (Moderator)',
                  hintText: 'VD: Cụm ĐHQG / Quận 1',
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: role == 'moderator'
                      ? AppTheme.textSecondary
                      : AppTheme.modPrimary,
                ),
                icon: const Icon(Icons.shield_outlined),
                label: Text(
                  role == 'moderator'
                      ? 'Thu hồi quyền Moderator'
                      : 'Cấp quyền Moderator',
                ),
                onPressed: () async {
                  await _service.updateUserRole(
                    u['id'].toString(),
                    role: role == 'moderator' ? 'user' : 'moderator',
                    moderatorArea: areaCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadAll();
                },
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              if (!isLocked)
                TextField(
                  controller: lockReasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lý do khóa tài khoản (tuỳ chọn)',
                  ),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      isLocked ? AppTheme.userPrimary : AppTheme.accentRose,
                ),
                icon: Icon(
                    isLocked ? Icons.lock_open_rounded : Icons.lock_rounded),
                label: Text(
                  isLocked ? 'Mở khóa tài khoản' : 'Khóa tài khoản vi phạm',
                ),
                onPressed: () async {
                  await _service.toggleUserLock(
                    u['id'].toString(),
                    isLocked: !isLocked,
                    lockReason: lockReasonCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadAll();
                },
              ),
            ] else
              const Text(
                'Tài khoản Quản trị viên hệ thống không thể thay đổi quyền tại đây.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBanQueueSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          builder: (_, ctrl) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hàng chờ đề xuất khóa tài khoản',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _banRecs.isEmpty
                      ? const Center(
                          child: Text('Chưa có đề xuất khóa tài khoản nào.'),
                        )
                      : ListView.builder(
                          controller: ctrl,
                          itemCount: _banRecs.length,
                          itemBuilder: (_, i) {
                            final r = _banRecs[i];
                            final book =
                                r['textbook'] as Map<String, dynamic>?;
                            final seller =
                                book?['seller'] as Map<String, dynamic>?;
                            final status = r['status']?.toString() ?? '';
                            final isPending = status == 'ban_recommended';
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            seller?['full_name']?.toString() ??
                                                'Tài khoản',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                        StatusBadge(
                                          code: status,
                                          isReport: true,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Email: ${seller?['email'] ?? ''}\nBài liên quan: ${book?['title'] ?? ''}\nLý do: ${r['reason'] ?? ''}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    if (isPending) ...[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                  minimumSize:
                                                      const Size(0, 40)),
                                              onPressed: () async {
                                                await _service
                                                    .resolveBanRecommendation(
                                                  r['id'].toString(),
                                                  action: 'reject',
                                                );
                                                if (ctx.mounted) {
                                                  Navigator.pop(ctx);
                                                }
                                                _loadAll();
                                              },
                                              child: const Text('Bác bỏ'),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                minimumSize:
                                                    const Size(0, 40),
                                                backgroundColor:
                                                    AppTheme.statusDangerBg,
                                                foregroundColor:
                                                    AppTheme.statusDangerFg,
                                              ),
                                              onPressed: () async {
                                                await _service
                                                    .resolveBanRecommendation(
                                                  r['id'].toString(),
                                                  action: 'approve',
                                                );
                                                if (ctx.mounted) {
                                                  Navigator.pop(ctx);
                                                }
                                                _loadAll();
                                              },
                                              child:
                                                  const Text('Đồng ý khóa'),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(NumberFormat fmt) {
    final chart = (_stats['daily_chart'] as List?) ?? [];
    final maxOrders = chart.fold<int>(1, (prev, e) {
      final c = (e['orders_count'] as num?)?.toInt() ?? 0;
      return c > prev ? c : prev;
    });

    final pendingPayouts = (_stats['pending_payouts_count'] as num?)?.toInt() ?? 0;
    final banRecs = (_stats['ban_recommendations_count'] as num?)?.toInt() ?? 0;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Mint Campus Revenue Hero Card (nền mint #10B981, chữ đậm #052E22)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Doanh thu phí sàn (5%)',
                        style: TextStyle(
                          color: AppTheme.onMint,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        fmt.format(_stats['total_platform_fee'] ?? 0),
                        style: const TextStyle(
                          color: AppTheme.onMint,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'GMV hoàn tất: ${fmt.format(_stats['total_gmv'] ?? 0)}',
                        style: const TextStyle(
                          color: AppTheme.onMint,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.onMint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: AppTheme.onMint,
                    size: 30,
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
              _kpiCard('Thành viên', '${_stats['total_users'] ?? 0}',
                  Icons.people_outline_rounded, AppTheme.modPrimary),
              _kpiCard('Tổng bài đăng', '${_stats['total_textbooks'] ?? 0}',
                  Icons.menu_book_outlined, AppTheme.userPrimary),
              _kpiCard('Chờ giải ngân', '$pendingPayouts',
                  Icons.pending_actions_rounded, const Color(0xFF7C3AED)),
              _kpiCard(
                'Đang giữ hộ',
                fmt.format(_stats['escrow_holding_amount'] ?? 0),
                Icons.shield_outlined,
                AppTheme.accentAmber,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Cần xử lý ngay
          if (pendingPayouts > 0 || banRecs > 0) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cần xử lý ngay',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    if (pendingPayouts > 0)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.payments_rounded,
                            color: Color(0xFF7C3AED)),
                        title: Text('$pendingPayouts đơn đang chờ giải ngân'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => setState(() => _currentIndex = 1),
                      ),
                    if (banRecs > 0 || _banRecs.isNotEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.gpp_bad_rounded,
                            color: AppTheme.accentRose),
                        title: Text(
                          banRecs > 0
                              ? '$banRecs đề xuất khóa tài khoản chờ duyệt'
                              : 'Lịch sử đề xuất khóa tài khoản (${_banRecs.length})',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _openBanQueueSheet,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Biểu đồ cột 7 ngày gần nhất
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Đơn hàng 7 ngày gần nhất',
                    style:
                        TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Đếm đơn tạo mới mỗi ngày (không tính đơn đã hủy)',
                    style:
                        TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 130,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: chart.map((item) {
                        final count =
                            (item['orders_count'] as num?)?.toInt() ?? 0;
                        final label = item['label']?.toString() ?? '';
                        final h = (count / maxOrders) * 86.0;
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '$count',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 22,
                              height: count > 0 ? h.clamp(10, 86) : 4,
                              decoration: BoxDecoration(
                                color: count > 0
                                    ? AppTheme.adminAccent
                                    : const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppTheme.textSecondary),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPayoutList(List<Map<String, dynamic>> list, NumberFormat fmt) {
    if (list.isEmpty) {
      return const Center(
        child: Text(
          'Không có đơn hàng nào trong mục này.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final o = list[i];
        final book = o['textbook'] as Map<String, dynamic>?;
        final seller = o['seller'] as Map<String, dynamic>?;
        final amount = (o['amount'] as num?)?.toInt() ?? 0;
        final rawFee = (o['platform_fee'] as num?)?.toInt() ?? 0;
        final fee = rawFee > 0 ? rawFee : (amount * 0.05).round();
        final payout = amount - fee;
        final isWaiting = o['order_status'] == 'waiting_payout';
        final bankName = seller?['bank_name']?.toString();
        final accNum = seller?['bank_account_number']?.toString();
        final accName = seller?['bank_account_name']?.toString();
        final hasBank = bankName != null && accNum != null && accNum.isNotEmpty;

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
                            fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    StatusBadge(
                      code: o['order_status']?.toString() ?? 'waiting_payout',
                      isOrder: true,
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
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                          Text(fmt.format(amount),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Phí sàn (5%)',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                          Text(fmt.format(fee),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.accentAmber)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Trả người bán',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textSecondary)),
                          Text(fmt.format(payout),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.userPrimary)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (hasBank)
                  Row(
                    children: [
                      const Icon(Icons.account_balance_rounded,
                          size: 16, color: AppTheme.adminPrimary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${seller?['full_name'] ?? ''} • $bankName - $accNum ($accName)',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        tooltip: 'Copy STK',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: accNum));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Đã copy số tài khoản!')),
                          );
                        },
                      ),
                    ],
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 18, color: Color(0xFFB91C1C)),
                        const SizedBox(width: 6),
                        const Expanded(
                          child: Text(
                            'Người bán chưa cập nhật STK ngân hàng.',
                            style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFB91C1C),
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await _service
                                .remindSellerBank(o['id'].toString());
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Đã gửi nhắc nhở cập nhật STK!')),
                              );
                            }
                          },
                          child: const Text('Nhắc cập nhật'),
                        ),
                      ],
                    ),
                  ),
                if (isWaiting && hasBank) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.adminAccent),
                    onPressed: () =>
                        _disburseDialog(o['id'].toString(), payout),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text('Xác nhận đã chuyển tiền'),
                  ),
                ],
                if (!isWaiting &&
                    o['payout_tx_code'] != null &&
                    o['payout_tx_code'].toString().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Mã giao dịch: ${o['payout_tx_code']}',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.userPrimary,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPayoutsTab(NumberFormat fmt) {
    final waiting = _orders
        .where((o) =>
            o['payment_method'] == 'payos' &&
            o['order_status'] == 'waiting_payout')
        .toList();
    final completed = _orders
        .where((o) =>
            o['payment_method'] == 'payos' && o['order_status'] == 'completed')
        .toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              indicatorColor: AppTheme.adminPrimary,
              labelColor: AppTheme.adminPrimary,
              unselectedLabelColor: AppTheme.textSecondary,
              tabs: [
                Tab(text: 'Chờ giải ngân (${waiting.length})'),
                Tab(text: 'Đã giải ngân (${completed.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPayoutList(waiting, fmt),
                _buildPayoutList(completed, fmt),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPostsTab(NumberFormat fmt) {
    const statuses = {
      'all': 'Tất cả',
      'pending_approval': 'Chờ duyệt',
      'available': 'Đang bán',
      'rejected': 'Bị từ chối',
      'removed': 'Đã gỡ',
    };

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          height: 54,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: statuses.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: _postStatusFilter == e.key,
                  onSelected: (_) {
                    setState(() => _postStatusFilter = e.key);
                    _loadAll();
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _books.isEmpty
              ? const Center(child: Text('Không có bài đăng nào.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: _books.length,
                  itemBuilder: (_, i) {
                    final b = _books[i];
                    final thumb =
                        b.imageUrls.isNotEmpty ? b.imageUrls.first : null;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 48,
                            height: 48,
                            color: const Color(0xFFF1F5F9),
                            child: thumb != null
                                ? CachedNetworkImage(
                                    imageUrl: thumb, fit: BoxFit.cover)
                                : const Icon(Icons.menu_book_rounded),
                          ),
                        ),
                        title: Text(
                          b.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              StatusBadge(code: b.status),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  b.isExchange
                                      ? 'Trao đổi'
                                      : fmt.format(b.price),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppTheme.accentRose),
                          onPressed: () async {
                            await _service.deleteTextbook(b.id);
                            _loadAll();
                          },
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Tìm theo tên hoặc email...',
                  prefixIcon: Icon(Icons.search_rounded, size: 20),
                ),
                onSubmitted: (v) {
                  setState(() => _userSearch = v);
                  _loadAll();
                },
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in {
                      null: 'Tất cả Role',
                      'user': 'Thành viên',
                      'moderator': 'Moderator',
                      'admin': 'Admin',
                    }.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(entry.value,
                              style: const TextStyle(fontSize: 12)),
                          selected: _userRoleFilter == entry.key,
                          onSelected: (_) {
                            setState(() => _userRoleFilter = entry.key);
                            _loadAll();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _users.length,
            itemBuilder: (_, i) {
              final u = _users[i];
              final role = u['role']?.toString() ?? 'user';
              final isLocked = u['is_locked'] == true;
              final name = u['full_name']?.toString() ?? 'Thành viên';

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => _openUserActionSheet(u),
                  leading: CircleAvatar(
                    backgroundColor: role == 'admin'
                        ? AppTheme.adminPrimary
                        : role == 'moderator'
                            ? AppTheme.modSoft
                            : AppTheme.userSoft,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: role == 'admin'
                            ? Colors.white
                            : role == 'moderator'
                                ? AppTheme.modPrimary
                                : AppTheme.userPrimary,
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(name,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      if (isLocked) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.lock_rounded,
                            size: 14, color: AppTheme.accentRose),
                      ],
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${u['email'] ?? ''}\n${u['university'] ?? u['area'] ?? 'Chưa cập nhật trường/khu vực'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          RoleBadge(role: role),
                          AccountBadge(
                            accountType:
                                u['account_type']?.toString() ?? 'student',
                            isVerified: u['is_verified'] == true,
                            role: role,
                          ),
                        ],
                      ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final titles = [
      'Tổng quan Admin',
      'Giải ngân PayOS',
      'Quản lý bài đăng',
      'Quản lý người dùng',
    ];
    final tabs = [
      _buildOverviewTab(fmt),
      _buildPayoutsTab(fmt),
      _buildPostsTab(fmt),
      _buildUsersTab(),
    ];

    return Theme(
      data: AppTheme.buildTheme(
        seed: AppTheme.adminPrimary,
        brightness: Theme.of(context).brightness,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Text(titles[_currentIndex]),
              const SizedBox(width: 8),
              const RoleBadge(role: 'admin'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadAll,
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Đăng xuất',
              onPressed: () => context.read<AuthProvider>().logout(),
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : tabs[_currentIndex],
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
      ),
    );
  }
}
