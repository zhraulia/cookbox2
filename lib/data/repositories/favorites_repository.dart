/// Repository Single Source of Truth untuk ID menu favorit pengguna.
class FavoritesRepository {
  FavoritesRepository({Set<String>? initialIds})
    : _favoriteIds = Set<String>.from(initialIds ?? const {});

  final Set<String> _favoriteIds;

  Set<String> getFavoriteIds() => Set.unmodifiable(_favoriteIds);

  bool isFavorite(String itemId) => _favoriteIds.contains(itemId);

  /// Menambah atau menghapus [itemId] dari daftar favorit.
  bool toggle(String itemId) {
    if (_favoriteIds.add(itemId)) {
      return true;
    }
    _favoriteIds.remove(itemId);
    return false;
  }
}
