import 'package:flutter/foundation.dart';

import '../../../data/repositories/order_repository.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/cart_item.dart';
import '../../../domain/models/delivery_location.dart';
import '../../../domain/models/order.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Hasil eksekusi checkout untuk ditindaklanjuti layar.
class CheckoutOutcome {
  const CheckoutOutcome({
    required this.order,
    this.paymentWarning,
  });

  final Order order;
  final String? paymentWarning;
}

/// ViewModel untuk layar Checkout (`CartCheckoutScreen`).
/// Menampung aturan bisnis ongkir, validasi input, pembuatan pesanan, dan
/// konfirmasi pembayaran QRIS/VA agar View tetap tipis.
class CartCheckoutViewModel extends ChangeNotifier {
  CartCheckoutViewModel({required this._orderRepository}) {
    submitOrderCommand = Command1<CheckoutOutcome, List<CartItem>>(
      _submitOrder,
    );
  }

  static const String deliveryOption = 'Diantar ke Alamat';
  static const String pickupOption = 'Ambil ke UMKM';
  static const int defaultDeliveryFee = 5000;

  final OrderRepository _orderRepository;

  late final Command1<CheckoutOutcome, List<CartItem>> submitOrderCommand;

  String _deliveryMethod = deliveryOption;
  String? _selectedPayment;
  DeliveryLocation? _deliveryLocation;

  String get deliveryMethod => _deliveryMethod;
  String? get selectedPayment => _selectedPayment;
  DeliveryLocation? get deliveryLocation => _deliveryLocation;
  bool get isSubmitting => submitOrderCommand.running;

  int get deliveryFee =>
      _deliveryMethod == deliveryOption ? defaultDeliveryFee : 0;

  int calculateTotal(int subtotal) => subtotal + deliveryFee;

  void setDeliveryMethod(String method) {
    if (_deliveryMethod == method) return;
    _deliveryMethod = method;
    notifyListeners();
  }

  void setSelectedPayment(String payment) {
    if (_selectedPayment == payment) return;
    _selectedPayment = payment;
    notifyListeners();
  }

  void setDeliveryLocation(DeliveryLocation location) {
    _deliveryLocation = location;
    notifyListeners();
  }

  /// Validasi sebelum mengirim pesanan; mengembalikan pesan error atau `null`.
  String? validateBeforeSubmit() {
    if (_deliveryMethod == deliveryOption && _deliveryLocation == null) {
      return 'Tentukan lokasi pengantaran terlebih dahulu';
    }
    if (_selectedPayment == null) {
      return 'Pilih metode pembayaran terlebih dahulu';
    }
    return null;
  }

  Future<Result<CheckoutOutcome>> _submitOrder(List<CartItem> items) async {
    final paymentMethod = _selectedPayment!;
    try {
      var order = await _orderRepository.createOrder(
        items: items,
        deliveryMethodLabel: _deliveryMethod,
        paymentMethodLabel: paymentMethod,
        address: _deliveryMethod == deliveryOption
            ? _deliveryLocation!.address
            : null,
        latitude: _deliveryMethod == deliveryOption
            ? _deliveryLocation!.latitude
            : null,
        longitude: _deliveryMethod == deliveryOption
            ? _deliveryLocation!.longitude
            : null,
      );

      String? paymentWarning;
      if (paymentMethod != 'Tunai Saat Terima/COD') {
        try {
          order = await _orderRepository.payOrder(order.id);
        } catch (_) {
          paymentWarning =
              'Pesanan dibuat, tetapi pembayaran belum terkonfirmasi.';
        }
      }

      return Result.ok(
        CheckoutOutcome(order: order, paymentWarning: paymentWarning),
      );
    } on ApiException catch (e) {
      return Result.error(e);
    } catch (e) {
      return Result.error(Exception('Pesanan gagal dikonfirmasi: $e'));
    }
  }

  @override
  void dispose() {
    submitOrderCommand.dispose();
    super.dispose();
  }
}
