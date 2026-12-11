import 'package:flutter/foundation.dart';

import '../../../data/repositories/order_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/order.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// ViewModel untuk layar detail satu pesanan (`OrderDetailScreen`).
class OrderDetailViewModel extends ChangeNotifier {
  OrderDetailViewModel({
    required this.orderCode,
    required this._orderRepository,
  }) {
    loadOrderCommand = Command0<Order>(_loadOrder);
    payOrderCommand = Command0<Order>(_payOrder);
  }

  final String orderCode;
  final OrderRepository _orderRepository;

  late final Command0<Order> loadOrderCommand;
  late final Command0<Order> payOrderCommand;

  Order? _order;
  bool _isNotFound = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;

  Order? get order => _order;
  bool get isLoading => loadOrderCommand.running || !_hasLoadedOnce;
  bool get isNotFound => _isNotFound;
  bool get isPaying => payOrderCommand.running;
  String? get errorMessage => _errorMessage;

  Future<Result<Order>> _loadOrder() async {
    _isNotFound = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _orderRepository.fetchOrderByCode(orderCode);
      _order = fetched;
      _hasLoadedOnce = true;
      return Result.ok(fetched);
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
      _order = updated;
      notifyListeners();
      return Result.ok(updated);
    } on ApiException catch (e) {
      return Result.error(e);
    } catch (_) {
      return Result.error(
        Exception('Pembayaran belum berhasil. Coba lagi.'),
      );
    }
  }

  @override
  void dispose() {
    loadOrderCommand.dispose();
    payOrderCommand.dispose();
    super.dispose();
  }
}
