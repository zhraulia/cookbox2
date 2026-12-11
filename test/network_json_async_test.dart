import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/model/auth_api_model.dart';
import 'package:nama_project/data/model/notification_api_model.dart';
import 'package:nama_project/data/model/order_api_model.dart';
import 'package:nama_project/data/repositories/order_repository.dart';
import 'package:nama_project/data/services/api_client.dart';
import 'package:nama_project/data/services/location_service.dart';
import 'package:nama_project/ui/orders/view_models/order_status_viewmodel.dart';
import 'package:nama_project/ui/orders/widgets/order_status_screen.dart';

import '../testing/fakes/fake_services.dart';

class _FailingOrderApiService extends FakeOrderApiService {
  @override
  Future<List<OrderApiModel>> fetchOrders() async {
    throw const ApiException(
      statusCode: 0,
      code: 'NETWORK_ERROR',
      message: 'Tidak dapat terhubung ke server.',
    );
  }
}

void main() {
  group('HTTP Client & LocationService', () {
    test(
      'ApiClient melempar ApiException INVALID_RESPONSE saat respons 200 bukan JSON valid',
      () async {
        final client = ApiClient(
          tokenStorage: FakeTokenStorage(),
          httpClient: MockClient(
            (_) async => http.Response('<html>error</html>', 200),
          ),
          baseUrl: 'http://localhost:8080',
        );

        await expectLater(
          client.get('/orders'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              'INVALID_RESPONSE',
            ),
          ),
        );
      },
    );

    test('LocationService menangani timeout dan JSON rusak dengan pesan jelas',
        () async {
      final timeoutService = LocationService(
        httpClient: MockClient(
          (_) => Future<http.Response>.error(TimeoutException('timeout')),
        ),
      );
      await expectLater(
        timeoutService.searchPlaces('Padang'),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('habis waktu'),
          ),
        ),
      );

      final badJsonService = LocationService(
        httpClient: MockClient((_) async => http.Response('not-json', 200)),
      );
      await expectLater(
        badJsonService.reverseGeocode(-0.9, 100.4),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Format respons layanan peta tidak valid'),
          ),
        ),
      );
    });
  });

  group('JSON Serialization & Safe Parsing', () {
    test('DTO request menghasilkan Map toJson yang sesuai kontrak', () {
      const loginReq = LoginRequestApiModel(
        phoneNumber: '8123456789',
        password: 'rahasia123',
      );
      expect(loginReq.toJson(), {
        'phoneNumber': '8123456789',
        'password': 'rahasia123',
      });

      const orderReq = CreateOrderRequestApiModel(
        deliveryMethod: 'diantar',
        paymentMethod: 'qris',
        items: [CreateOrderItemApiModel(menuId: '1', quantity: 2)],
        deliveryAddress: 'Padang',
        deliveryLatitude: -0.9,
        deliveryLongitude: 100.4,
      );
      expect(orderReq.toJson(), {
        'deliveryMethod': 'diantar',
        'paymentMethod': 'qris',
        'items': [
          {'menuId': '1', 'quantity': 2},
        ],
        'deliveryAddress': 'Padang',
        'deliveryLatitude': -0.9,
        'deliveryLongitude': 100.4,
      });
    });

    test(
      'OrderApiModel & NotificationFeedApiModel melempar FormatException (bukan TypeError) jika field invalid',
      () {
        expect(
          () => OrderApiModel.fromJson({'id': 'CKB-1', 'items': []}),
          throwsA(isA<FormatException>()),
        );
        expect(
          () => NotificationFeedApiModel.fromJson({
            'unreadCount': 'bukan-angka',
            'items': [],
          }),
          throwsA(isA<FormatException>()),
        );
      },
    );
  });

  group('Asynchronous UI State', () {
    testWidgets(
      'OrderStatusScreen tetap menampilkan ErrorBanner saat refresh gagal walau ada seed orders',
      (tester) async {
        final orderRepo = OrderRepository(
          apiService: _FailingOrderApiService(),
          includeSeedOrders: true,
        );
        final orderStatusVm = OrderStatusViewModel(orderRepository: orderRepo);

        await tester.pumpWidget(
          MultiProvider(
            providers: buildAppProviders(
              orderRepository: orderRepo,
              orderStatusViewModel: orderStatusVm,
              notificationApiService: FakeNotificationApiService(),
              fcmService: const FakeFcmService(),
            ),
            child: const MaterialApp(home: OrderStatusScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tidak dapat terhubung ke server.'), findsOneWidget);
        expect(find.text('Ayam Geprek Sambal Korek'), findsWidgets);
      },
    );
  });
}
