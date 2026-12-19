import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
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

  static const List<Map<String, dynamic>> _categories = [
    {'key': null, 'label': 'Tất cả', 'icon': Icons.grid_view_rounded},
    {'key': 'textbook', 'label': 'Giáo trình', 'icon': Icons.menu_book_rounded},
    {'key': 'dorm', 'label': 'Đồ trọ', 'icon': Icons.bed_outlined},
    {'key': 'electronics', 'label': 'Điện tử', 'icon': Icons.laptop_mac_rounded},
    {'key': 'stationery', 'label': 'Dụng cụ', 'icon': Icons.edit_outlined},
    {'key': 'other', 'label': 'Khác', 'icon': Icons.category_outlined},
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const FilterBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TextbookProvider>();
    final user = context.watch<AuthProvider>().user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.surfaceDark : Colors.white;
    final border = isDark ? AppTheme.borderDark : AppTheme.borderLight;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'UniPass Market',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            if (user != null)
              Text(
                'Khu vực: ${user.displayLocation}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (v) => provider.setSearchQuery(v),
                        decoration: InputDecoration(
                          hintText: 'Tìm sách, môn học, đồ cũ...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          filled: true,
                          fillColor: isDark ? AppTheme.bgDark : AppTheme.inputFill,
                          contentPadding: const EdgeInsets.symmetric(vertical: 11),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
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
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: _openFilter,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppTheme.userPrimary.withValues(alpha: 0.2)
                              : AppTheme.userSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.userPrimary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: AppTheme.userPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = _categories[index];
                      final key = cat['key'] as String?;
                      final selected = provider.category == key;
                      return InkWell(
                        onTap: () => provider.setCategory(key),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: selected
                                ? (isDark
                                    ? AppTheme.userPrimary.withValues(alpha: 0.22)
                                    : AppTheme.userSoft)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? AppTheme.userPrimary : border,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                cat['icon'] as IconData,
                                size: 15,
                                color: selected
                                    ? AppTheme.userPrimary
                                    : AppTheme.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                cat['label'] as String,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppTheme.userPrimary
                                      : AppTheme.textSecondary,
                                ),
                              ),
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
          Divider(color: border, height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.loadTextbooks,
              child: provider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : provider.items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 110),
                            Icon(Icons.search_off_rounded,
                                size: 52, color: AppTheme.textSecondary),
                            SizedBox(height: 10),
                            Center(
                              child: Text(
                                'Chưa có sản phẩm phù hợp.',
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(14),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.65,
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
