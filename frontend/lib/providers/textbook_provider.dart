import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/textbook_model.dart';
import '../services/textbook_service.dart';

class TextbookProvider extends ChangeNotifier {
  final TextbookService _service = TextbookService();

  List<TextbookModel> _items = [];
  Set<String> _favoriteIds = {};
  bool _isLoading = false;
  String? _error;

  String? _searchQuery;
  String? _category;
  String? _faculty;
  String? _university;
  String? _area;
  String? _accountType;
  bool _verifiedOnly = false;
  int? _minPrice;
  int? _maxPrice;
  int? _minCondition;
  String _sort = 'newest';
  String? _preferredUniversity;

  List<TextbookModel> get items => _items;
  Set<String> get favoriteIds => _favoriteIds;
  List<TextbookModel> get favoriteItems =>
      _items.where((b) => _favoriteIds.contains(b.id)).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get category => _category;
  String? get faculty => _faculty;
  String? get university => _university;
  String? get area => _area;
  String? get accountType => _accountType;
  bool get verifiedOnly => _verifiedOnly;
  int? get minPrice => _minPrice;
  int? get maxPrice => _maxPrice;
  int? get minCondition => _minCondition;
  String get sort => _sort;

  bool isFavorite(String id) => _favoriteIds.contains(id);

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('favorite_book_ids') ?? [];
    _favoriteIds = saved.toSet();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    if (_favoriteIds.contains(id)) {
      _favoriteIds.remove(id);
    } else {
      _favoriteIds.add(id);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorite_book_ids', _favoriteIds.toList());
  }

  void setPreferredUniversity(String? university) {
    _preferredUniversity = university;
  }

  Future<void> loadTextbooks() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final fetched = await _service.fetchTextbooks(
        q: _searchQuery,
        category: _category,
        faculty: _faculty,
        university: _university,
        area: _area,
        accountType: _accountType,
        verifiedOnly: _verifiedOnly,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        minCondition: _minCondition,
        sort: _sort,
      );

      if (_university == null &&
          _area == null &&
          _preferredUniversity != null &&
          _preferredUniversity!.isNotEmpty &&
          _sort == 'newest') {
        final pref = _preferredUniversity!.toLowerCase();
        fetched.sort((a, b) {
          final aMatch = a.displayUniversity.toLowerCase().contains(pref) ? 0 : 1;
          final bMatch = b.displayUniversity.toLowerCase().contains(pref) ? 0 : 1;
          return aMatch.compareTo(bMatch);
        });
      }

      _items = fetched;
    } catch (e) {
      _error = 'Không thể tải danh sách sản phẩm.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String? query) {
    _searchQuery = query;
    loadTextbooks();
  }

  void setCategory(String? category) {
    _category = category;
    loadTextbooks();
  }

  void applyFilters({
    String? category,
    String? faculty,
    String? university,
    String? area,
    String? accountType,
    bool verifiedOnly = false,
    int? minPrice,
    int? maxPrice,
    int? minCondition,
    String sort = 'newest',
  }) {
    _category = category;
    _faculty = faculty;
    _university = university;
    _area = area;
    _accountType = accountType;
    _verifiedOnly = verifiedOnly;
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    _minCondition = minCondition;
    _sort = sort;
    loadTextbooks();
  }

  void clearFilters() {
    _searchQuery = null;
    _category = null;
    _faculty = null;
    _university = null;
    _area = null;
    _accountType = null;
    _verifiedOnly = false;
    _minPrice = null;
    _maxPrice = null;
    _minCondition = null;
    _sort = 'newest';
    loadTextbooks();
  }
}
