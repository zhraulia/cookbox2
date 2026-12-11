import '../../domain/models/item.dart';
import '../services/api_client.dart';

/// Repository Single Source of Truth untuk menu favorit pengguna.
class FavoritesRepository {
  FavoritesRepository({Set<String>? initialIds, this._apiClient})
    : _favoriteIds = Set<String>.from(initialIds ?? const {});

  final Set<String> _favoriteIds;
  final ApiClient? _apiClient;
  final Map<String, Item> _favoriteItems = {};

  Set<String> getFavoriteIds() => Set.unmodifiable(_favoriteIds);

  List<Item> getFavoriteItems() => List.unmodifiable(_favoriteItems.values);

  bool isFavorite(String itemId) => _favoriteIds.contains(itemId);

  Future<List<Item>> fetchFavorites() async {
    if (_apiClient == null) return getFavoriteItems();

    final raw = await _apiClient.get('/favorites');
    if (raw is! List) {
      throw const FormatException('Format daftar favorit tidak valid.');
    }

    _favoriteIds.clear();
    _favoriteItems.clear();
    for (final value in raw.whereType<Map>()) {
      final item = Item.fromJson(Map<String, dynamic>.from(value));
      if (item.id.isNotEmpty) {
        _favoriteIds.add(item.id);
        _favoriteItems[item.id] = item;
      }
    }
    return getFavoriteItems();
  }

  Future<void> addFavorite(String itemId) async {
    final apiClient = _apiClient;
    if (apiClient != null) await apiClient.put('/favorites/$itemId');
    _favoriteIds.add(itemId);
  }

  Future<void> removeFavorite(String itemId) async {
    final apiClient = _apiClient;
    if (apiClient != null) await apiClient.delete('/favorites/$itemId');
    _favoriteIds.remove(itemId);
    _favoriteItems.remove(itemId);
  }

  /// Menambah atau menghapus [itemId] melalui API jika tersedia.
  Future<bool> toggle(String itemId) async {
    if (isFavorite(itemId)) {
      await removeFavorite(itemId);
      return false;
    }
    await addFavorite(itemId);
    return true;
  }
}
