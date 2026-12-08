import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/textbook_model.dart';
import '../../services/textbook_service.dart';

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
      return const Center(child: Text('Chưa có bài đăng nào trong mục này.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final b = books[i];
        return Card(
          child: ListTile(
            title: Text(b.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              b.isExchange
                  ? 'Trao đổi: ${b.exchangeTarget ?? ''}'
                  : fmt.format(b.price),
            ),
            trailing: PopupMenuButton<String>(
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
                if (!b.isExchange && b.status != 'sold')
                  const PopupMenuItem(
                    value: 'edit_price',
                    child: Text('Chỉnh sửa giá'),
                  ),
                if (b.status != 'sold')
                  const PopupMenuItem(
                    value: 'mark_sold',
                    child: Text('Đánh dấu Đã bán'),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Xóa bài đăng', style: TextStyle(color: Colors.red)),
                ),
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
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tin tôi đăng'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Đang bán'),
              Tab(text: 'Đã bán'),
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
            final selling = allBooks.where((b) => b.status != 'sold').toList();
            final sold = allBooks.where((b) => b.status == 'sold').toList();

            return TabBarView(
              children: [
                _buildList(selling, currencyFmt),
                _buildList(sold, currencyFmt),
              ],
            );
          },
        ),
      ),
    );
  }
}
