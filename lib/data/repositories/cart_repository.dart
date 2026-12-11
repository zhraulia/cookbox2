import '../../domain/models/cart_item.dart';
import '../../domain/models/item.dart';

/// Repository Single Source of Truth untuk state keranjang belanja.
class CartRepository {
  CartRepository();

  final Map<String, CartItem> _items = {};

  List<CartItem> getItems() => List.unmodifiable(_items.values);

  void addItem(Item item) {
    final current = _items[item.id];
    _items[item.id] = CartItem(
      item: item,
      quantity: (current?.quantity ?? 0) + 1,
    );
  }

  bool increaseQuantity(String itemId) {
    final current = _items[itemId];
    if (current == null) return false;
    _items[itemId] = CartItem(
      item: current.item,
      quantity: current.quantity + 1,
    );
    return true;
  }

  bool decreaseQuantity(String itemId) {
    final current = _items[itemId];
    if (current == null || current.quantity <= 1) return false;
    _items[itemId] = CartItem(
      item: current.item,
      quantity: current.quantity - 1,
    );
    return true;
  }

  bool removeItem(String itemId) => _items.remove(itemId) != null;

  bool clearMerchant(String merchantName) {
    final keysToRemove = _items.entries
        .where((entry) => entry.value.item.merchantName == merchantName)
        .map((entry) => entry.key)
        .toList();
    if (keysToRemove.isEmpty) return false;
    for (final key in keysToRemove) {
      _items.remove(key);
    }
    return true;
  }

  bool clear() {
    if (_items.isEmpty) return false;
    _items.clear();
    return true;
  }
}
