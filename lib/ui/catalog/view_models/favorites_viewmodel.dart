import 'package:flutter/foundation.dart';

import '../../../data/repositories/favorites_repository.dart';
import '../../../data/repositories/item_repository.dart';
import '../../../domain/models/item.dart';

/// ViewModel untuk mengelola menu favorit pengguna (`FavoritesScreen` & tombol favorit).
/// Menggabungkan data dari [FavoritesRepository] dan [ItemRepository] di lapisan
/// ViewModel sehingga kedua Repository tetap terisolasi.
class FavoritesViewModel extends ChangeNotifier {
  FavoritesViewModel({
    required this._favoritesRepository,
    required this._itemRepository,
  });

  final FavoritesRepository _favoritesRepository;
  final ItemRepository _itemRepository;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Set<String> get favoriteIds => _favoritesRepository.getFavoriteIds();

  bool isFavorite(String itemId) => _favoritesRepository.isFavorite(itemId);

  /// Daftar domain model [Item] yang masuk ke favorit pengguna.
  List<Item> get favoriteItems {
    final ids = favoriteIds;
    final cachedItems = [
      ..._itemRepository.getCachedItems(),
      ..._favoritesRepository.getFavoriteItems(),
    ];
    final uniqueItems = <String, Item>{
      for (final item in cachedItems) item.id: item,
    };
    return uniqueItems.values.where((item) => ids.contains(item.id)).toList();
  }

  Future<void> loadFavorites() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _favoritesRepository.fetchFavorites();
    } on Object catch (error) {
      _errorMessage = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggle(String itemId) async {
    _errorMessage = null;
    try {
      await _favoritesRepository.toggle(itemId);
    } on Object catch (error) {
      _errorMessage = error.toString();
    }
    notifyListeners();
  }
}
