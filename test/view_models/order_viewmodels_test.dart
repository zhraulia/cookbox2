import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:nama_project/data/model/order_api_model.dart';
import 'package:nama_project/data/repositories/location_repository.dart';
import 'package:nama_project/data/repositories/order_repository.dart';
import 'package:nama_project/data/services/location_service.dart';
import 'package:nama_project/domain/models/cart_item.dart';
import 'package:nama_project/domain/models/delivery_location.dart';
import 'package:nama_project/domain/models/item.dart';
import 'package:nama_project/domain/models/order.dart';
import 'package:nama_project/domain/models/review.dart';
import 'package:nama_project/ui/orders/view_models/cart_checkout_viewmodel.dart';
import 'package:nama_project/ui/orders/view_models/location_picker_viewmodel.dart';
import 'package:nama_project/ui/orders/view_models/order_detail_viewmodel.dart';
import 'package:nama_project/ui/orders/view_models/review_viewmodel.dart';
import 'package:nama_project/utils/result.dart';

import '../../testing/fakes/fake_services.dart';

const _sampleItem = Item(
  id: '1',
  title: 'Ayam Geprek',
  subtitle: 'Sambal korek',
  description: 'Enak',
  merchantName: 'Dapur Bu Tini',
  category: 'Paket Masak',
  price: 18000,
);

void main() {
  group('CartCheckoutViewModel', () {
    test('menghitung ongkir, total, dan validasi metode sebelum submit',
        () async {
      final orderRepo = OrderRepository(apiService: FakeOrderApiService());
      final vm = CartCheckoutViewModel(orderRepository: orderRepo);

      expect(vm.deliveryFee, 5000);
      expect(vm.calculateTotal(18000), 23000);
      expect(vm.validateBeforeSubmit(), 'Tentukan lokasi pengantaran terlebih dahulu');

      vm.setDeliveryLocation(
        const DeliveryLocation(
          latitude: -0.9,
          longitude: 100.4,
          address: 'Padang',
        ),
      );
      expect(vm.validateBeforeSubmit(), 'Pilih metode pembayaran terlebih dahulu');

      vm.setDeliveryMethod(CartCheckoutViewModel.pickupOption);
      expect(vm.deliveryFee, 0);
      vm.setSelectedPayment('QRIS/Saldo Digital');
      expect(vm.validateBeforeSubmit(), isNull);

      await vm.submitOrderCommand.execute([
        const CartItem(item: _sampleItem, quantity: 1),
      ]);
      final result = vm.submitOrderCommand.result;
      expect(result, isA<Ok<CheckoutOutcome>>());
      expect((result! as Ok<CheckoutOutcome>).value.order.paymentStatus, 'paid');
    });
  });

  group('OrderDetailViewModel', () {
    test('memuat detail pesanan dan menandai 404 dengan isNotFound', () async {
      final orderRepo = OrderRepository(
        apiService: FakeOrderApiService(
          orders: [
            OrderApiModel(
              id: 'CKB-100',
              items: const [],
              deliveryMethod: 'ambil_sendiri',
              deliveryAddress: null,
              paymentMethod: 'qris',
              paymentStatus: 'unpaid',
              subtotal: 18000,
              deliveryFee: 0,
              total: 18000,
              createdAt: DateTime(2026, 12, 11, 10),
              status: 'dikemas',
            ),
          ],
        ),
      );

      final foundVm = OrderDetailViewModel(
        orderCode: 'CKB-100',
        orderRepository: orderRepo,
      );
      await foundVm.loadOrderCommand.execute();
      expect(foundVm.isNotFound, isFalse);
      expect(foundVm.order?.id, 'CKB-100');

      await foundVm.payOrderCommand.execute();
      expect(foundVm.order?.paymentStatus, 'paid');

      final missingVm = OrderDetailViewModel(
        orderCode: 'CKB-404',
        orderRepository: orderRepo,
      );
      await missingVm.loadOrderCommand.execute();
      expect(missingVm.isNotFound, isTrue);
    });
  });

  group('LocationPickerViewModel', () {
    test('inisialisasi dari initialLocation dan pilih hasil pencarian',
        () async {
      final locationRepo = LocationRepository(
        locationService: LocationService(
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode([
                {
                  'lat': '-0.915',
                  'lon': '100.459',
                  'display_name': 'Unand Padang',
                },
              ]),
              200,
            ),
          ),
        ),
      );
      final vm = LocationPickerViewModel(
        locationRepository: locationRepo,
        initialLocation: const DeliveryLocation(
          latitude: -0.95,
          longitude: 100.36,
          address: 'Pasar Raya',
        ),
      );

      await vm.initLocationCommand.execute();
      expect(vm.isLoadingInitialLocation, isFalse);
      expect(vm.currentAddress, 'Pasar Raya');

      final target = vm.selectSearchResult(
        const DeliveryLocation(
          latitude: -0.915,
          longitude: 100.459,
          address: 'Unand Padang',
        ),
      );
      expect(target.latitude, -0.915);
      expect(vm.buildSelectedLocation().address, 'Unand Padang');
      vm.dispose();
    });
  });

  group('ReviewViewModel', () {
    test('mengelola rating, label, validasi, dan submit ulasan', () async {
      final order = Order(
        id: 'CKB-1',
        items: const [CartItem(item: _sampleItem, quantity: 1)],
        deliveryMethod: 'Ambil di UMKM',
        deliveryAddress: 'Ambil Sendiri',
        paymentMethod: 'QRIS',
        subtotal: 18000,
        deliveryFee: 0,
        total: 18000,
      );
      final orderRepo = OrderRepository(apiService: FakeOrderApiService());
      final vm = ReviewViewModel(order: order, orderRepository: orderRepo);

      expect(vm.validateRating(), isFalse);
      expect(vm.ratingError, isNotNull);

      vm.setRating(5);
      expect(vm.ratingLabel, 'Sangat Puas!');
      expect(vm.validateRating(), isTrue);

      await vm.submitReviewCommand.execute('  Mantap dan segar sekali!  ');
      final res = vm.submitReviewCommand.result;
      expect(res, isA<Ok<Review>>());
      expect((res! as Ok<Review>).value.comment, 'Mantap dan segar sekali!');
    });
  });
}
