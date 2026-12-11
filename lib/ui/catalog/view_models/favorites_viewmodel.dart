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

  Set<String> get favoriteIds => _favoritesRepository.getFavoriteIds();

  bool isFavorite(String itemId) => _favoritesRepository.isFavorite(itemId);

  /// Daftar domain model [Item] yang masuk ke favorit pengguna.
  List<Item> get favoriteItems {
    final ids = favoriteIds;
    return _itemRepository
        .getCachedItems()
        .where((item) => ids.contains(item.id))
        .toList();
  }

  void toggle(String itemId) {
    _favoritesRepository.toggle(itemId);
    notifyListeners();
  }
}
