import 'package:flutter/foundation.dart';

import '../../../data/repositories/order_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/review.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Input pemuatan daftar pesanan.
typedef LoadOrdersParams = ({bool forceReload, bool simulateError});

/// ViewModel untuk daftar & status pesanan (`OrderStatusScreen`) yang berbagi
/// state pesanan lintas layar via `MultiProvider` (bukan singleton global).
class OrderStatusViewModel extends ChangeNotifier {
  OrderStatusViewModel({required OrderRepository orderRepository})
    : _orderRepository = orderRepository,
      _orders = List<Order>.from(orderRepository.getCachedOrders()) {
    loadOrdersCommand = Command1<List<Order>, LoadOrdersParams>(_loadOrders);
  }

  final OrderRepository _orderRepository;

  late final Command1<List<Order>, LoadOrdersParams> loadOrdersCommand;

  List<Order> _orders;
  String? _errorMessage;

  List<Order> get orders => List.unmodifiable(_orders);
  bool get isLoading => loadOrdersCommand.running;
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
      _orders = List<Order>.from(fetched);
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

  /// Menyisipkan atau memperbarui satu pesanan hasil respons server di posisi teratas.
  void addServerOrder(Order order) {
    _orderRepository.upsertCachedOrder(order);
    _orders = List<Order>.from(_orderRepository.getCachedOrders());
    notifyListeners();
  }

  /// Memperbarui status pesanan pada repository dan UI.
  void updateOrderStatus(String orderId, OrderStatus newStatus) {
    _orderRepository.updateOrderStatus(orderId, newStatus);
    _orders = List<Order>.from(_orderRepository.getCachedOrders());
    notifyListeners();
  }

  /// Menambahkan atau memperbarui ulasan pada pesanan.
  void addReview(String orderId, Review review) {
    _orderRepository.addReview(orderId, review);
    _orders = List<Order>.from(_orderRepository.getCachedOrders());
    notifyListeners();
  }

  /// Menghapus ulasan dari pesanan.
  void removeReview(String orderId) {
    _orderRepository.removeReview(orderId);
    _orders = List<Order>.from(_orderRepository.getCachedOrders());
    notifyListeners();
  }

  @override
  void dispose() {
    loadOrdersCommand.dispose();
    super.dispose();
  }
}
