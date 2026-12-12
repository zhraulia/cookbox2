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

/// Input pemuatan daftar pesanan.
typedef LoadOrdersParams = ({bool forceReload, bool simulateError});

/// ViewModel untuk daftar & status pesanan (`OrderStatusScreen`) yang berbagi
/// state pesanan lintas layar via `MultiProvider` (bukan singleton global).
class OrderStatusViewModel extends ChangeNotifier {
  OrderStatusViewModel({
    required OrderRepository orderRepository,
    ItemRepository? itemRepository,
  }) : _orderRepository = orderRepository,
       _itemRepository = itemRepository,
       _orders = _enrichWithCatalog(
         orderRepository.getCachedOrders(),
         itemRepository?.getCachedItems(),
       ) {
    loadOrdersCommand = Command1<List<Order>, LoadOrdersParams>(_loadOrders);
    deleteReviewCommand = Command1<void, String>(_deleteReview);
  }

  final OrderRepository _orderRepository;
  final ItemRepository? _itemRepository;

  late final Command1<List<Order>, LoadOrdersParams> loadOrdersCommand;
  late final Command1<void, String> deleteReviewCommand;

  List<Order> _orders;
  String? _errorMessage;

  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoading => loadOrdersCommand.running;
  bool get isDeletingReview => deleteReviewCommand.running;
  String? get errorMessage => _errorMessage;

  Future<void> loadOrders({
    bool simulateError = false,
    bool forceReload = false,
  }) async {
    await loadOrdersCommand.execute((
      forceReload: forceReload,
      simulateError: simulateError,
    ));
  }

  Future<Result<List<Order>>> _loadOrders(LoadOrdersParams params) async {
    if (_orders.isNotEmpty && !params.forceReload) {
      return Result.ok(_orders);
    }

    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _orderRepository.fetchOrders(
        simulateError: params.simulateError,
      );
      _orders = await _resolveOrdersWithImages(fetched);
      return Result.ok(_orders);
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return Result.error(e);
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return Result.error(Exception(_errorMessage));
    } finally {
      notifyListeners();
    }
  }

  /// Menyegarkan daftar pesanan secara senyap saat notifikasi FCM pesanan
  /// (`order_status`, `order_confirmed`, `payment`) masuk di foreground.
  Future<void> refreshOrdersFromNotification() async {
    if (isLoading) return;
    try {
      final fetched = await _orderRepository.fetchOrders();
      _orders = await _resolveOrdersWithImages(fetched);
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      debugPrint('[OrderStatusViewModel] Gagal auto-refresh dari FCM: $e');
    }
  }

  /// Menyinkronkan daftar pesanan di memori dari cache terbaru repository.
  void syncFromRepository() {
    _orders = _enrichWithCatalog(
      _orderRepository.getCachedOrders(),
      _itemRepository?.getCachedItems(),
    );
    notifyListeners();
  }

  /// Menyisipkan atau memperbarui satu pesanan hasil respons server di posisi teratas.
  void addServerOrder(Order order) {
    _orderRepository.upsertCachedOrder(order);
    syncFromRepository();
  }

  /// Memperbarui status pesanan pada repository dan UI.
  void updateOrderStatus(String orderId, OrderStatus newStatus) {
    _orderRepository.updateOrderStatus(orderId, newStatus);
    syncFromRepository();
  }

  /// Menambahkan atau memperbarui ulasan pada pesanan di cache lokal.
  void addReview(String orderId, Review review) {
    _orderRepository.addReview(orderId, review);
    syncFromRepository();
  }

  /// Menghapus ulasan dari pesanan di cache lokal.
  void removeReview(String orderId) {
    _orderRepository.removeReview(orderId);
    syncFromRepository();
  }

  Future<Result<void>> _deleteReview(String orderId) async {
    try {
      await _orderRepository.deleteReview(orderId);
      syncFromRepository();
      return const Result.ok(null);
    } on ApiException catch (e) {
      return Result.error(e);
    } catch (e) {
      return Result.error(Exception(errorMessageOf(e)));
    }
  }

  /// Menggabungkan `imageUrl` dari katalog menu (`ItemRepository`) ke item pesanan
  /// yang berasal dari `GET /orders` (karena tabel `order_items` tidak menyimpan foto).
  Future<List<Order>> _resolveOrdersWithImages(List<Order> rawOrders) async {
    final itemRepo = _itemRepository;
    if (itemRepo == null || rawOrders.isEmpty) {
      return List<Order>.from(rawOrders);
    }

    var catalog = itemRepo.getCachedItems();
    var enriched = _enrichWithCatalog(rawOrders, catalog);

    final stillMissingImage = enriched.any(
      (order) => order.items.any((ci) => ci.item.imageUrl == null),
    );
    if (stillMissingImage && itemRepo.platformApiClient != null) {
      try {
        catalog = await itemRepo.fetchItems();
        enriched = _enrichWithCatalog(rawOrders, catalog);
      } catch (_) {
        // Abaikan jika katalog gagal diambil; tetap tampilkan pesanan dengan fallback ikon.
      }
    }
    return enriched;
  }

  static List<Order> _enrichWithCatalog(
    List<Order> orders,
    List<Item>? catalogItems,
  ) {
    if (catalogItems == null || catalogItems.isEmpty) {
      return List<Order>.from(orders);
    }

    final byId = <String, String>{};
    final byTitleMerchant = <String, String>{};
    for (final menu in catalogItems) {
      final url = menu.imageUrl?.trim();
      if (url == null || url.isEmpty) continue;
      byId[menu.id] = url;
      byTitleMerchant['${menu.title.toLowerCase()}|${menu.merchantName.toLowerCase()}'] =
          url;
    }
    if (byId.isEmpty) return List<Order>.from(orders);

    return orders.map((order) {
      var changed = false;
      final updatedItems = order.items.map((cartItem) {
        final currentUrl = cartItem.item.imageUrl?.trim();
        if (currentUrl != null && currentUrl.isNotEmpty) return cartItem;

        final matchedUrl =
            byId[cartItem.item.id] ??
            byTitleMerchant['${cartItem.item.title.toLowerCase()}|${cartItem.item.merchantName.toLowerCase()}'];
        if (matchedUrl == null) return cartItem;

        changed = true;
        return CartItem(
          item: cartItem.item.copyWith(imageUrl: matchedUrl),
          quantity: cartItem.quantity,
        );
      }).toList();

      return changed ? order.copyWith(items: updatedItems) : order;
    }).toList();
  }

  @override
  void dispose() {
    loadOrdersCommand.dispose();
    deleteReviewCommand.dispose();
    super.dispose();
  }
}
