import '../../domain/models/cart_item.dart';
import '../../domain/models/item.dart';
import '../services/cart_api_service.dart';

/// Repository Single Source of Truth untuk state keranjang belanja.
class CartRepository {
  CartRepository({required this._apiService});

  final CartApiService _apiService;
  final Map<String, CartItem> _items = {};

  List<CartItem> getItems() => List.unmodifiable(_items.values);

  /// Memuat snapshot keranjang dari server dan mengganti cache lokal.
  Future<void> loadCart() async {
    final serverItems = await _apiService.fetchCart();
    final nextItems = <String, CartItem>{
      for (final item in serverItems) item.menuId: item.toDomain(),
    };
    _items
      ..clear()
      ..addAll(nextItems);
  }

  /// Menambahkan item ke server dan menyimpan responsnya di cache lokal.
  Future<void> addItem(Item item) async {
    final updated = await _apiService.addItem(menuId: item.id, quantity: 1);
    _items[updated.menuId] = updated.toDomain();
  }

  Future<bool> increaseQuantity(String itemId) async {
    final current = _items[itemId];
    if (current == null) return false;
    final updated = await _apiService.updateQuantity(
      menuId: itemId,
      quantity: current.quantity + 1,
    );
    _items[itemId] = updated.toDomain();
    return true;
  }

  Future<bool> decreaseQuantity(String itemId) async {
    final current = _items[itemId];
    if (current == null || current.quantity <= 1) return false;
    final updated = await _apiService.updateQuantity(
      menuId: itemId,
      quantity: current.quantity - 1,
    );
    _items[itemId] = updated.toDomain();
    return true;
  }

  Future<bool> removeItem(String itemId) async {
    if (!_items.containsKey(itemId)) return false;
    await _apiService.deleteItem(itemId);
    _items.remove(itemId);
    return true;
  }

  /// Menghapus hanya item UMKM terpilih dari server dan cache lokal.
  Future<bool> clearMerchant(String merchantName) async {
    final itemsToRemove = _items.values
        .where((item) => item.item.merchantName == merchantName)
        .toList();
    if (itemsToRemove.isEmpty) return false;

    await Future.wait(
      itemsToRemove.map((item) async {
        final itemId = item.item.id;
        await _apiService.deleteItem(itemId);
        _items.remove(itemId);
      }),
    );
    return true;
  }

  /// Mengosongkan cache lokal saja, tanpa mengirim permintaan ke server.
  bool clear() {
    if (_items.isEmpty) return false;
    _items.clear();
    return true;
  }
}
