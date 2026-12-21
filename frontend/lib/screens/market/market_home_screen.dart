import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/textbook_provider.dart';
import '../../widgets/book_card.dart';
import 'book_detail_screen.dart';
import 'filter_bottom_sheet.dart';

// Bảng màu Mint Campus
const _mint = Color(0xFF10B981);
const _mintDark = Color(0xFF047857);
const _onMint = Color(0xFF052E22);
const _amber = Color(0xFFFBBF24);
const _bg = Color(0xFFF8FAF9);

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
    {
      'key': 'electronics',
      'label': 'Điện tử',
      'icon': Icons.laptop_mac_rounded
    },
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: _mint),
      child: Scaffold(
        backgroundColor: isDark ? AppTheme.bgDark : _bg,
        body: RefreshIndicator(
          color: _mintDark,
          onRefresh: provider.loadTextbooks,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(provider, user?.displayLocation, isDark),
              ),
              SliverToBoxAdapter(child: _buildBanner()),
              SliverToBoxAdapter(child: _buildCategories(provider, isDark)),
              if (provider.isLoading)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: _mint),
                  ),
                )
              else if (provider.items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off_rounded,
                          size: 52, color: AppTheme.textSecondary),
                      SizedBox(height: 10),
                      Text(
                        'Chưa có sản phẩm phù hợp.\nThử từ khóa hoặc danh mục khác nhé.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 18),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.65,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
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
                      childCount: provider.items.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Đầu trang nền mint, bo góc dưới, ô tìm kiếm nằm bên trong.
  Widget _buildHeader(
      TextbookProvider provider, String? location, bool isDark) {
    final fieldColor = isDark ? AppTheme.surfaceDark : Colors.white;
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(99),
      borderSide: BorderSide.none,
    );

    return Container(
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 14, 16, 20),
      decoration: const BoxDecoration(
        color: _mint,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'UniPass Market',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _onMint,
            ),
          ),
          if (location != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                'Khu vực: $location',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _onMint,
                ),
              ),
            ),
          const SizedBox(height: 14),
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
                    fillColor: fieldColor,
                    contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    border: pill,
                    enabledBorder: pill,
                    focusedBorder: pill.copyWith(
                      borderSide: const BorderSide(color: _onMint, width: 1.5),
                    ),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Xóa tìm kiếm',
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
              IconButton(
                tooltip: 'Bộ lọc',
                onPressed: _openFilter,
                style: IconButton.styleFrom(
                  backgroundColor: _onMint,
                  foregroundColor: Colors.white,
                  fixedSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBanner() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _amber,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pass đồ cuối kỳ',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _onMint,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Sách cũ của bạn, bạn khác đang cần.',
                  style: TextStyle(fontSize: 12.5, color: _onMint),
                ),
              ],
            ),
          ),
          Icon(Icons.auto_stories_rounded, size: 40, color: _onMint),
        ],
      ),
    );
  }

  /// Danh mục dạng icon tròn, cuộn ngang.
  Widget _buildCategories(TextbookProvider provider, bool isDark) {
    final idleColor = isDark ? AppTheme.surfaceDark : Colors.white;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _categories.map((cat) {
          final key = cat['key'] as String?;
          final selected = provider.category == key;
          return InkWell(
            onTap: () => provider.setCategory(key),
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 74,
              child: Column(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? _mint : idleColor,
                    ),
                    child: Icon(
                      cat['icon'] as IconData,
                      size: 24,
                      color: selected ? _onMint : (isDark ? _mint : _mintDark),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    cat['label'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                      color: selected
                          ? (isDark ? _mint : _mintDark)
                          : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
