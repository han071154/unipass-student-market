import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/textbook_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/moderator_service.dart';
import '../../widgets/status_badge.dart';

class ModeratorDashboardScreen extends StatefulWidget {
  const ModeratorDashboardScreen({super.key});

  @override
  State<ModeratorDashboardScreen> createState() =>
      _ModeratorDashboardScreenState();
}

class _ModeratorDashboardScreenState extends State<ModeratorDashboardScreen> {
  final _service = ModeratorService();

  int _currentIndex = 0;
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  List<TextbookModel> _pendingPosts = [];
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _verifications = [];
  final Set<String> _failedVerImageIds = {};
  final Map<String, int> _verImageRetrySeed = {};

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
        _service.fetchPendingPosts(),
        _service.fetchReports(),
        _service.fetchVerifications(),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _pendingPosts = results[1] as List<TextbookModel>;
        _reports = results[2] as List<Map<String, dynamic>>;
        _verifications = results[3] as List<Map<String, dynamic>>;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi tải dữ liệu kiểm duyệt: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _zoomImage(String url) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            shape: const Border(),
          ),
          body: Center(
            child: InteractiveViewer(child: CachedNetworkImage(imageUrl: url)),
          ),
        ),
      ),
    );
  }

  Future<void> _rejectPostDialog(TextbookModel book) async {
    const quickReasons = [
      'Tin rác / Shop quảng cáo công nghiệp',
      'Ảnh mờ hoặc không đúng thực tế',
      'Thiếu khu vực giao dịch rõ ràng',
      'Nội dung hoặc giá không hợp lệ',
    ];
    String selected = quickReasons.first;
    final customCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Từ chối bài đăng'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ...quickReasons.map((r) => RadioListTile<String>(
                      value: r,
                      groupValue: selected,
                      contentPadding: EdgeInsets.zero,
                      title: Text(r, style: const TextStyle(fontSize: 13.5)),
                      onChanged: (v) => setDlg(() => selected = v!),
                    )),
                TextField(
                  controller: customCtrl,
                  decoration:
                      const InputDecoration(hintText: 'Lý do khác (tuỳ chọn)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppTheme.accentRose),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Từ chối'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final reason = customCtrl.text.trim().isNotEmpty
          ? customCtrl.text.trim()
          : selected;
      await _service.rejectPost(book.id, reason);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã từ chối bài đăng và gửi thông báo.')),
        );
      }
      _loadAll();
    }
  }

  Widget _buildPostsTab(NumberFormat fmt) {
    if (_pendingPosts.isEmpty) {
      return const Center(
        child: Text(
          'Không có bài đăng nào đang chờ duyệt.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _pendingPosts.length,
        itemBuilder: (_, i) {
          final b = _pendingPosts[i];
          final thumb = b.imageUrls.isNotEmpty ? b.imageUrls.first : null;
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 72,
                          height: 72,
                          color: const Color(0xFFF1F5F9),
                          child: thumb != null
                              ? GestureDetector(
                                  onTap: () => _zoomImage(thumb),
                                  child: CachedNetworkImage(
                                    imageUrl: thumb,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(Icons.menu_book_rounded),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              b.isExchange
                                  ? 'Trao đổi: ${b.exchangeTarget ?? ''}'
                                  : fmt.format(b.price),
                              style: const TextStyle(
                                color: AppTheme.modPrimary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${b.seller?.fullName ?? 'Ẩn danh'} • ${b.displayUniversity}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (b.description != null && b.description!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      b.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 42),
                            foregroundColor: AppTheme.accentRose,
                          ),
                          onPressed: () => _rejectPostDialog(b),
                          child: const Text('Từ chối'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 42),
                            backgroundColor: AppTheme.modPrimary,
                          ),
                          onPressed: () async {
                            await _service.approvePost(b.id);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Đã duyệt bài hiển thị!')),
                              );
                            }
                            _loadAll();
                          },
                          child: const Text('Duyệt hiển thị'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportsTab() {
    if (_reports.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có báo cáo vi phạm nào.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _reports.length,
        itemBuilder: (_, i) {
          final r = _reports[i];
          final book = r['textbook'] as Map<String, dynamic>?;
          final reporter = r['reporter'] as Map<String, dynamic>?;
          final isPending = r['status'] == 'pending';

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          book?['title']?.toString() ?? 'Bài đăng đã xóa',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (book != null && book['status'] != null)
                        StatusBadge(
                          code: book['status'].toString(),
                          prefix: 'Bài',
                        ),
                      StatusBadge(
                        code: r['status']?.toString() ?? 'pending',
                        isReport: true,
                        prefix: 'Báo cáo',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Lý do: ${r['reason']}',
                    style: const TextStyle(
                      color: Color(0xFFB91C1C),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  if (r['details'] != null &&
                      r['details'].toString().isNotEmpty)
                    Text(
                      'Chi tiết: ${r['details']}',
                      style: const TextStyle(
                          fontSize: 12.5, color: AppTheme.textSecondary),
                    ),
                  Text(
                    'Người báo cáo: ${reporter?['full_name'] ?? 'Ẩn danh'}',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  if (isPending) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 38)),
                          onPressed: () async {
                            await _service.resolveReport(
                              r['id'].toString(),
                              action: 'dismiss',
                            );
                            _loadAll();
                          },
                          child: const Text('Bỏ qua (Giữ bài)'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            backgroundColor: AppTheme.accentAmber,
                          ),
                          onPressed: () async {
                            await _service.resolveReport(
                              r['id'].toString(),
                              action: 'remove',
                            );
                            _loadAll();
                          },
                          child: const Text('Gỡ bài & Cảnh cáo'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 38),
                            backgroundColor: AppTheme.accentRose,
                          ),
                          onPressed: () async {
                            await _service.resolveReport(
                              r['id'].toString(),
                              action: 'recommend_ban',
                            );
                            _loadAll();
                          },
                          child: const Text('Gỡ & Đề xuất khóa TK'),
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
    );
  }

  Widget _buildVerificationsTab() {
    if (_verifications.isEmpty) {
      return const Center(
        child: Text(
          'Không có hồ sơ xác thực nào.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _verifications.length,
        itemBuilder: (_, i) {
          final v = _verifications[i];
          final verId = v['id'].toString();
          final user = v['user'] as Map<String, dynamic>?;
          final docUrl = v['document_url']?.toString() ?? '';
          final isPending = v['status'] == 'pending';
          final hasImgError =
              docUrl.isEmpty || _failedVerImageIds.contains(verId);
          final retrySeed = _verImageRetrySeed[verId] ?? 0;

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
                          user?['full_name']?.toString() ?? 'Thành viên',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      AccountBadge(
                        accountType: v['account_type']?.toString() ?? 'student',
                        isVerified: v['status'] == 'approved',
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${user?['email'] ?? ''} • ${v['institution_or_area'] ?? ''}',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  if (docUrl.isNotEmpty)
                    GestureDetector(
                      onTap: hasImgError ? null : () => _zoomImage(docUrl),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: CachedNetworkImage(
                          key: ValueKey('$verId-$retrySeed'),
                          imageUrl: docUrl,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            height: 150,
                            color: AppTheme.bgLight,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, __, ___) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted &&
                                  !_failedVerImageIds.contains(verId)) {
                                setState(
                                    () => _failedVerImageIds.add(verId));
                              }
                            });
                            return Container(
                              height: 150,
                              width: double.infinity,
                              color: AppTheme.statusDangerBg,
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.broken_image_outlined,
                                      size: 36,
                                      color: AppTheme.statusDangerFg),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Không tải được ảnh giấy tờ (404/lỗi mạng)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.statusDangerFg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 34),
                                    ),
                                    icon: const Icon(Icons.refresh_rounded,
                                        size: 16),
                                    label: const Text('Tải lại ảnh'),
                                    onPressed: () {
                                      setState(() {
                                        _failedVerImageIds.remove(verId);
                                        _verImageRetrySeed[verId] =
                                            retrySeed + 1;
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.statusDangerBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          'Thiếu ảnh giấy tờ xác thực',
                          style: TextStyle(
                            color: AppTheme.statusDangerFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  if (!hasImgError) ...[
                    const SizedBox(height: 4),
                    const Text(
                      'Chạm vào ảnh để phóng to kiểm tra',
                      style: TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                  if (isPending) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              foregroundColor: AppTheme.accentRose,
                            ),
                            onPressed: () async {
                              await _service.reviewVerification(
                                verId,
                                action: 'reject',
                                reason: 'Ảnh giấy tờ lỗi hoặc chưa rõ thông tin.',
                              );
                              _loadAll();
                            },
                            child: const Text('Từ chối'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            onPressed: hasImgError
                                ? null
                                : () async {
                                    await _service.reviewVerification(
                                      verId,
                                      action: 'approve',
                                    );
                                    _loadAll();
                                  },
                            child: const Text('Cấp huy hiệu'),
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
    );
  }

  Widget _buildProfileTab() {
    final auth = context.watch<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final user = auth.user;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFFE0F2FE),
                  child: Icon(Icons.shield_rounded,
                      size: 28, color: AppTheme.modPrimary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Cộng tác viên',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      Text(user?.email ?? '',
                          style: const TextStyle(
                              fontSize: 12.5, color: AppTheme.textSecondary)),
                      const SizedBox(height: 4),
                      Text(
                        'Phụ trách: ${user?.moderatorArea ?? 'Toàn khu vực'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.modPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Text(
                        '${_stats['approved_today'] ?? 0}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.modPrimary,
                        ),
                      ),
                      const Text('Đã duyệt hôm nay',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Text(
                        '${_stats['resolved_reports'] ?? 0}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.userPrimary,
                        ),
                      ),
                      const Text('Báo cáo đã xử lý',
                          style: TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('Chế độ tối (Dark Mode)'),
                value: themeProv.isDark,
                activeThumbColor: AppTheme.modPrimary,
                onChanged: (_) => themeProv.toggle(),
              ),
              const Divider(height: 1),
              ListTile(
                leading:
                    const Icon(Icons.logout_rounded, color: AppTheme.accentRose),
                title: const Text(
                  'Đăng xuất',
                  style: TextStyle(
                      color: AppTheme.accentRose, fontWeight: FontWeight.w600),
                ),
                onTap: () => auth.logout(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
    final titles = [
      'Duyệt bài đăng',
      'Xử lý báo cáo',
      'Xác thực tài khoản',
      'Hồ sơ Kiểm duyệt',
    ];
    final tabs = [
      _buildPostsTab(fmt),
      _buildReportsTab(),
      _buildVerificationsTab(),
      _buildProfileTab(),
    ];

    return Theme(
      data: AppTheme.buildTheme(
        seed: AppTheme.modPrimary,
        brightness: Theme.of(context).brightness,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Text(titles[_currentIndex]),
              const SizedBox(width: 8),
              const RoleBadge(role: 'moderator'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadAll,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : tabs[_currentIndex],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          destinations: [
            NavigationDestination(
              icon: Badge(
                isLabelVisible: (_stats['pending_posts'] ?? 0) > 0,
                label: Text('${_stats['pending_posts'] ?? 0}'),
                child: const Icon(Icons.fact_check_outlined),
              ),
              selectedIcon: const Icon(Icons.fact_check_rounded),
              label: 'Duyệt bài',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: (_stats['pending_reports'] ?? 0) > 0,
                label: Text('${_stats['pending_reports'] ?? 0}'),
                child: const Icon(Icons.flag_outlined),
              ),
              selectedIcon: const Icon(Icons.flag_rounded),
              label: 'Báo cáo',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: (_stats['pending_verifications'] ?? 0) > 0,
                label: Text('${_stats['pending_verifications'] ?? 0}'),
                child: const Icon(Icons.verified_user_outlined),
              ),
              selectedIcon: const Icon(Icons.verified_user_rounded),
              label: 'Xác thực',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Cá nhân',
            ),
          ],
        ),
      ),
    );
  }
}
