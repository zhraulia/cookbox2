import 'package:flutter/foundation.dart';

import '../../../data/repositories/item_repository.dart';
import '../../../domain/models/item.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// ViewModel untuk layar Beranda (`HomeScreen`): mengelola pemuatan katalog menu,
/// pencarian teks, dan filter multi-kategori.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required this._itemRepository}) {
    loadItemsCommand = Command0<List<Item>>(_loadItems);
  }

  static const List<String> defaultFilterCategories = [
    'Paket Masak',
    'Segar',
    'Lauk Instan',
    'Hemat Kos',
  ];

  final ItemRepository _itemRepository;

  late final Command0<List<Item>> loadItemsCommand;

  List<Item> _items = [];
  List<String> _filterCategories = defaultFilterCategories;
  String _searchQuery = '';
  Set<String> _selectedCategories = {};
  String _errorMessage = '';
  bool _hasLoadedOnce = false;

  bool get isLoading =>
      loadItemsCommand.running || (!_hasLoadedOnce && _errorMessage.isEmpty);
  bool get hasError => _errorMessage.isNotEmpty && !loadItemsCommand.running;
  String get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  Set<String> get selectedCategories => Set.unmodifiable(_selectedCategories);
  List<Item> get items => List.unmodifiable(_items);
  List<String> get filterCategories => List.unmodifiable(_filterCategories);

  /// Daftar menu hasil penyaringan berdasarkan query pencarian dan kategori terpilih.
  List<Item> get filteredItems {
    final query = _searchQuery.trim().toLowerCase();
    return _items.where((item) {
      final matchesQuery =
          query.isEmpty ||
          '${item.title} ${item.merchantName} ${item.category} ${item.subtitle}'
              .toLowerCase()
              .contains(query);
      final matchesCategory =
          _selectedCategories.isEmpty ||
          _selectedCategories.any(
            (category) => category.toLowerCase() == item.category.toLowerCase(),
          );
      return matchesQuery && matchesCategory;
    }).toList();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategories(Set<String> categories) {
    _selectedCategories = Set<String>.from(categories);
    notifyListeners();
  }

  Future<Result<List<Item>>> _loadItems() async {
    _errorMessage = '';
    notifyListeners();
    try {
      final results = await Future.wait([
        _itemRepository.fetchItems(),
        _itemRepository.fetchCategories(),
      ]);
      final data = results[0] as List<Item>;
      final categories = results[1] as List<String>;
      _items = data;
      _filterCategories = categories.isEmpty
          ? defaultFilterCategories
          : categories;
      _hasLoadedOnce = true;
      return Result.ok(data);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _hasLoadedOnce = true;
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    loadItemsCommand.dispose();
    super.dispose();
  }
}
