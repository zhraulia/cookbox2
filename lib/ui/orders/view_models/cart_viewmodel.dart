import 'package:flutter/foundation.dart';

import '../../../data/repositories/cart_repository.dart';
import '../../../domain/models/cart_item.dart';
import '../../../domain/models/item.dart';

/// ViewModel untuk mengelola state keranjang belanja lintas layar.
class CartViewModel extends ChangeNotifier {
  CartViewModel({required this._cartRepository});

  final CartRepository _cartRepository;

  List<CartItem> get items => _cartRepository.getItems();

  /// Mengelompokkan item keranjang per UMKM berdasarkan [Item.merchantName].
  Map<String, List<CartItem>> get itemsByMerchant {
    final grouped = <String, List<CartItem>>{};
    for (final cartItem in items) {
      final merchant = cartItem.item.merchantName;
      grouped.putIfAbsent(merchant, () => <CartItem>[]).add(cartItem);
    }
    final unmodifiableMap = grouped.map(
      (merchant, list) => MapEntry(merchant, List<CartItem>.unmodifiable(list)),
    );
    return Map.unmodifiable(unmodifiableMap);
  }

  int get totalQuantity =>
      items.fold(0, (total, cartItem) => total + cartItem.quantity);

  int get subtotalPrice =>
      items.fold(0, (total, cartItem) => total + cartItem.subtotal);

  int subtotalFor(String merchantName) {
    return items
        .where((cartItem) => cartItem.item.merchantName == merchantName)
        .fold(0, (total, cartItem) => total + cartItem.subtotal);
  }

  List<CartItem> itemsFor(String merchantName) {
    return List.unmodifiable(
      items.where((cartItem) => cartItem.item.merchantName == merchantName),
    );
  }

  Future<void> loadCart() async {
    await _cartRepository.loadCart();
    notifyListeners();
  }

  Future<void> addItem(Item item) async {
    await _cartRepository.addItem(item);
    notifyListeners();
  }

  Future<void> increaseQuantity(String itemId) async {
    if (await _cartRepository.increaseQuantity(itemId)) {
      notifyListeners();
    }
  }

  Future<void> decreaseQuantity(String itemId) async {
    if (await _cartRepository.decreaseQuantity(itemId)) {
      notifyListeners();
    }
  }

  Future<void> removeItem(String itemId) async {
    if (await _cartRepository.removeItem(itemId)) {
      notifyListeners();
    }
  }

  Future<void> clearMerchant(String merchantName) async {
    try {
      await _cartRepository.clearMerchant(merchantName);
    } finally {
      notifyListeners();
    }
  }

  bool clear() {
    if (_cartRepository.clear()) {
      notifyListeners();
      return true;
    }
    return false;
  }
}
