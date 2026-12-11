import 'item.dart';

/// Satu menu dan jumlah porsinya di dalam keranjang.
class CartItem {
  const CartItem({required this.item, required this.quantity});

  final Item item;
  final int quantity;

  int get subtotal => (item.price ?? 0) * quantity;
}
