import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config/app_theme.dart';
import '../../models/textbook_model.dart';
import '../../services/textbook_service.dart';
import '../../widgets/status_badge.dart';

class MyBooksScreen extends StatefulWidget {
  const MyBooksScreen({super.key});

  @override
  State<MyBooksScreen> createState() => _MyBooksScreenState();
}

class _MyBooksScreenState extends State<MyBooksScreen> {
  final _service = TextbookService();
  late Future<List<TextbookModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchMyPosts();
  }

  void _reload() {
    setState(() {
      _future = _service.fetchMyPosts();
    });
  }

  Future<void> _editPriceDialog(TextbookModel book) async {
    final priceCtrl = TextEditingController(text: book.price.toString());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chỉnh sửa giá bán'),
        content: TextField(
          controller: priceCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Giá mới (VNĐ)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newPrice = int.tryParse(priceCtrl.text.trim());
              if (newPrice == null || newPrice < 0) return;
              await _service.updateTextbook(book.id, price: newPrice);
              if (ctx.mounted) Navigator.pop(ctx);
              _reload();
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<TextbookModel> books, NumberFormat fmt) {
    if (books.isEmpty) {
      return const Center(
        child: Text(
          'Chưa có bài đăng nào trong mục này.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final b = books[i];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(code: b.status),
                    PopupMenuButton<String>(
                      onSelected: (action) async {
                        if (action == 'edit_price') {
                          await _editPriceDialog(b);
                        } else if (action == 'mark_sold') {
                          await _service.updateTextbook(b.id, status: 'sold');
                          _reload();
                        } else if (action == 'delete') {
                          await _service.deleteTextbook(b.id);
                          _reload();
                        }
                      },
                      itemBuilder: (_) => [
                        if (!b.isExchange && b.status == 'available')
                          const PopupMenuItem(
                            value: 'edit_price',
                            child: Text('Chỉnh sửa giá'),
                          ),
                        if (b.status == 'available')
                          const PopupMenuItem(
                            value: 'mark_sold',
                            child: Text('Đánh dấu Đã bán'),
                          ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Xóa bài đăng',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ],
                ),
                Text(
                  b.isExchange
                      ? 'Trao đổi: ${b.exchangeTarget ?? ''}'
                      : fmt.format(b.price),
                  style: const TextStyle(
                    color: AppTheme.userPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (b.status == 'rejected' &&
                    b.rejectReason != null &&
                    b.rejectReason!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Lý do từ chối: ${b.rejectReason}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tin tôi đăng'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppTheme.mintDark,
            labelColor: AppTheme.mintDark,
            unselectedLabelColor: AppTheme.textSecondary,
            tabs: [
              Tab(text: 'Đang bán'),
              Tab(text: 'Chờ duyệt'),
              Tab(text: 'Bị từ chối'),
              Tab(text: 'Đã bán / ẩn'),
            ],
          ),
        ),
        body: FutureBuilder<List<TextbookModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final allBooks = snapshot.data ?? [];
            final selling = allBooks
                .where((b) => b.status == 'available' || b.status == 'reserved')
                .toList();
            final pending = allBooks
                .where((b) => b.status == 'pending_approval')
                .toList();
            final rejected =
                allBooks.where((b) => b.status == 'rejected').toList();
            final closed = allBooks
                .where((b) => b.status == 'sold' || b.status == 'removed')
                .toList();

            return TabBarView(
              children: [
                _buildList(selling, currencyFmt),
                _buildList(pending, currencyFmt),
                _buildList(rejected, currencyFmt),
                _buildList(closed, currencyFmt),
              ],
            );
          },
        ),
      ),
    );
  }
}
