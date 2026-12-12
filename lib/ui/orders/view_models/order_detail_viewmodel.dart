import 'package:flutter/foundation.dart';

import '../../../data/repositories/item_repository.dart';
import '../../../data/repositories/order_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/cart_item.dart';
import '../../../domain/models/item.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../utils/command.dart';
import '../../../utils/error_message.dart';
import '../../../utils/result.dart';

/// ViewModel untuk layar detail satu pesanan (`OrderDetailScreen`).
class OrderDetailViewModel extends ChangeNotifier {
  OrderDetailViewModel({
    required this.orderCode,
    required this._orderRepository,
    this._itemRepository,
  }) {
    loadOrderCommand = Command0<Order>(_loadOrder);
    payOrderCommand = Command0<Order>(_payOrder);
    deleteReviewCommand = Command0<void>(_deleteReview);
  }

  final String orderCode;
  final OrderRepository _orderRepository;
  final ItemRepository? _itemRepository;

  late final Command0<Order> loadOrderCommand;
  late final Command0<Order> payOrderCommand;
  late final Command0<void> deleteReviewCommand;

  Order? _order;
  bool _isNotFound = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;

  Order? get order => _order;
  bool get isLoading => loadOrderCommand.running || !_hasLoadedOnce;
  bool get isNotFound => _isNotFound;
  bool get isPaying => payOrderCommand.running;
  bool get isDeletingReview => deleteReviewCommand.running;
  String? get errorMessage => _errorMessage;

  /// Memperbarui objek ulasan pada detail pesanan setelah disimpan dari `ReviewScreen`.
  void setReview(Review review) {
    final current = _order;
    if (current == null) return;
    _order = current.copyWith(review: review);
    notifyListeners();
  }

  Future<Result<Order>> _loadOrder() async {
    _isNotFound = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _orderRepository.fetchOrderByCode(orderCode);
      final enriched = _enrichOrderWithCatalog(
        fetched,
        _itemRepository?.getCachedItems(),
      );
      _order = enriched;
      _hasLoadedOnce = true;
      return Result.ok(enriched);
    } on ApiException catch (e) {
      _isNotFound = e.statusCode == 404;
      _errorMessage = e.message;
      _hasLoadedOnce = true;
      return Result.error(e);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _hasLoadedOnce = true;
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  Future<Result<Order>> _payOrder() async {
    final current = _order;
    if (current == null) {
      return Result.error(Exception('Data pesanan belum dimuat.'));
    }

    try {
      final updated = await _orderRepository.payOrder(current.id);
      final enriched = _enrichOrderWithCatalog(
        updated,
        _itemRepository?.getCachedItems(),
      );
      _order = enriched;
      notifyListeners();
      return Result.ok(enriched);
    } on ApiException catch (e) {
      return Result.error(e);
    } catch (_) {
      return Result.error(
        Exception('Pembayaran belum berhasil. Coba lagi.'),
      );
    }
  }

  Future<Result<void>> _deleteReview() async {
    final current = _order;
    if (current == null || current.review == null) {
      return Result.error(Exception('Ulasan tidak ditemukan.'));
    }

    try {
      await _orderRepository.deleteReview(current.id);
      _order = current.copyWith(removeReview: true);
      notifyListeners();
      return const Result.ok(null);
    } on ApiException catch (e) {
      return Result.error(e);
    } catch (e) {
      return Result.error(Exception(errorMessageOf(e)));
    }
  }

  Order _enrichOrderWithCatalog(Order order, List<Item>? catalogItems) {
    if (catalogItems == null || catalogItems.isEmpty) return order;
    final byId = <String, String>{};
    for (final menu in catalogItems) {
      final url = menu.imageUrl?.trim();
      if (url != null && url.isNotEmpty) byId[menu.id] = url;
    }
    if (byId.isEmpty) return order;

    var changed = false;
    final items = order.items.map((cartItem) {
      if (cartItem.item.imageUrl != null &&
          cartItem.item.imageUrl!.trim().isNotEmpty) {
        return cartItem;
      }
      final url = byId[cartItem.item.id];
      if (url == null) return cartItem;
      changed = true;
      return CartItem(
        item: cartItem.item.copyWith(imageUrl: url),
        quantity: cartItem.quantity,
      );
    }).toList();

    return changed ? order.copyWith(items: items) : order;
  }

  @override
  void dispose() {
    loadOrderCommand.dispose();
    payOrderCommand.dispose();
    deleteReviewCommand.dispose();
    super.dispose();
  }
}
