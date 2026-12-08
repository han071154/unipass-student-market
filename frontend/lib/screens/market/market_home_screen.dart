import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/textbook_provider.dart';
import '../../widgets/book_card.dart';
import 'book_detail_screen.dart';
import 'filter_bottom_sheet.dart';

class MarketHomeScreen extends StatefulWidget {
  const MarketHomeScreen({super.key});

  @override
  State<MarketHomeScreen> createState() => _MarketHomeScreenState();
}

class _MarketHomeScreenState extends State<MarketHomeScreen> {
  final _searchCtrl = TextEditingController();

  static const List<Map<String, String?>> _categories = [
    {'key': null, 'label': 'Tất cả'},
    {'key': 'textbook', 'label': 'Giáo trình'},
    {'key': 'dorm', 'label': 'Đồ trọ'},
    {'key': 'electronics', 'label': 'Điện tử'},
    {'key': 'stationery', 'label': 'Dụng cụ học tập'},
    {'key': 'other', 'label': 'Khác'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userUni = context.read<AuthProvider>().user?.university;
      final provider = context.read<TextbookProvider>();
      provider.setPreferredUniversity(userUni);
      provider.loadFavorites();
      provider.loadTextbooks();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openFilter() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const FilterBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TextbookProvider>();
    final userUni = context.watch<AuthProvider>().user?.university;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'UniPass Market',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            if (userUni != null && userUni.isNotEmpty)
              Text(
                'Ưu tiên gần $userUni',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.grey.shade600,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Bộ lọc nâng cao',
            onPressed: _openFilter,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              onSubmitted: (value) => provider.setSearchQuery(value),
              decoration: InputDecoration(
                hintText: 'Tìm tên sách, môn học, đồ dùng...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                          provider.setSearchQuery(null);
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final selected = provider.category == cat['key'];
                return ChoiceChip(
                  label: Text(cat['label']!),
                  selected: selected,
                  onSelected: (_) => provider.setCategory(cat['key']),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.loadTextbooks,
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : provider.items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(
                              child: Text('Chưa có sản phẩm phù hợp.'),
                            ),
                          ],
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(14),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.70,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: provider.items.length,
                          itemBuilder: (context, index) {
                            final book = provider.items[index];
                            return BookCard(
                              textbook: book,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        BookDetailScreen(textbook: book),
                                  ),
                                );
                              },
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
