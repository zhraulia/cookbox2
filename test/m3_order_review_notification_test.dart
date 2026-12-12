import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/api_config.dart';
import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/model/order_api_model.dart';
import 'package:nama_project/data/repositories/auth_repository.dart';
import 'package:nama_project/data/repositories/item_repository.dart';
import 'package:nama_project/data/repositories/notification_repository.dart';
import 'package:nama_project/data/repositories/order_repository.dart';
import 'package:nama_project/data/services/api_client.dart';
import 'package:nama_project/data/services/order_api_service.dart';
import 'package:nama_project/domain/models/cart_item.dart';
import 'package:nama_project/domain/models/item.dart';
import 'package:nama_project/domain/models/order.dart';
import 'package:nama_project/domain/models/review.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/catalog/widgets/menu_catalog_screen.dart';
import 'package:nama_project/ui/core/notification_coordinator.dart';
import 'package:nama_project/ui/notifications/view_models/notification_viewmodel.dart';
import 'package:nama_project/ui/notifications/widgets/notifications_screen.dart';
import 'package:nama_project/ui/orders/view_models/order_detail_viewmodel.dart';
import 'package:nama_project/ui/orders/view_models/order_status_viewmodel.dart';
import 'package:nama_project/ui/orders/view_models/review_viewmodel.dart';
import 'package:nama_project/ui/orders/widgets/order_detail_screen.dart';
import 'package:nama_project/ui/orders/widgets/order_status_screen.dart';
import 'package:nama_project/ui/orders/widgets/review_screen.dart';
import 'package:nama_project/utils/result.dart';
import 'package:nama_project/utils/validators.dart';

import '../testing/fakes/fake_services.dart';

// 1x1 PNG transparan valid untuk pengujian UI Image.memory & upload multipart.
final _samplePngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _CountingOrderApiService extends FakeOrderApiService {
  _CountingOrderApiService({super.orders});

  int fetchOrdersCount = 0;
  int deleteReviewCount = 0;

  @override
  Future<List<OrderApiModel>> fetchOrders() async {
    fetchOrdersCount++;
    return super.fetchOrders();
  }

  @override
  Future<void> deleteReview(String kode) async {
    deleteReviewCount++;
    return super.deleteReview(kode);
  }
}

class _StreamableFcmService extends FakeFcmService {
  final StreamController<RemoteMessage> foregroundController =
      StreamController<RemoteMessage>.broadcast();

  @override
  Stream<RemoteMessage> get onForegroundMessage => foregroundController.stream;

  void emitForeground(RemoteMessage message) {
    foregroundController.add(message);
  }

  Future<void> close() => foregroundController.close();
}

OrderApiModel _completedOrderDto({ReviewApiModel? review}) {
  return OrderApiModel(
    id: 'CKB-89753',
    items: const [
      OrderItemApiModel(
        menuId: '2',
        title: 'Cah Kangkung Terasi',
        merchantName: 'Pasar Segar Bu Sari',
        price: 8500,
        quantity: 1,
      ),
    ],
    deliveryMethod: 'diantar',
    deliveryAddress: 'Kost Bougenville No. 12, Padang',
    paymentMethod: 'qris',
    paymentStatus: 'paid',
    subtotal: 8500,
    deliveryFee: 5000,
    total: 13500,
    createdAt: DateTime(2026, 12, 11, 10),
    status: 'selesai',
    review: review,
  );
}

void main() {
  group('ApiConfig & OrderApiService CRUD Ulasan + Multipart Foto', () {
    test('ApiConfig.resolveMediaUrl menyelesaikan path relatif dan URL penuh',
        () {
      expect(
        ApiConfig.resolveMediaUrl('/uploads/reviews/rev_1.jpg'),
        '${ApiConfig.baseUrl}/uploads/reviews/rev_1.jpg',
      );
      expect(
        ApiConfig.resolveMediaUrl('https://cdn.example.com/foto.jpg'),
        'https://cdn.example.com/foto.jpg',
      );
      expect(ApiConfig.resolveMediaUrl('   '), isNull);
      expect(ApiConfig.resolveMediaUrl(null), isNull);
    });

    test(
      'OrderApiService mengirim JSON untuk ulasan tanpa foto dan multipart saat ada foto',
      () async {
        final recordedRequests = <http.BaseRequest>[];
        final tokenStorage = FakeTokenStorage();
        await tokenStorage.saveToken('jwt-m3-token');

        final mockClient = MockClient.streaming((request, bodyStream) async {
          recordedRequests.add(request);
          await bodyStream.drain<void>();

          if (request.method == 'DELETE') {
            return http.StreamedResponse(const Stream.empty(), 204);
          }

          final photoUrl = request.headers['content-type']?.contains(
                    'multipart/form-data',
                  ) ==
                  true
              ? '/uploads/reviews/review_89753.png'
              : null;

          final responseJson = jsonEncode({
            'id': '10',
            'rating': 5,
            'comment': 'Sayurannya segar dan cepat sampai!',
            'photoUrl': photoUrl,
            'createdAt': '2026-12-12T10:00:00+07:00',
          });
          return http.StreamedResponse(
            Stream.value(utf8.encode(responseJson)),
            request.method == 'POST' ? 201 : 200,
            headers: {'content-type': 'application/json'},
          );
        });

        final apiClient = ApiClient(
          tokenStorage: tokenStorage,
          httpClient: mockClient,
          baseUrl: 'http://localhost:8080',
        );
        final service = OrderApiService(apiClient: apiClient);

        // 1. POST tanpa foto -> application/json
        final createdNoPhoto = await service.createReview(
          'CKB-89753',
          rating: 5,
          comment: 'Sayurannya segar dan cepat sampai!',
        );
        expect(createdNoPhoto.photoUrl, isNull);
        expect(recordedRequests.last.method, 'POST');
        expect(
          recordedRequests.last.url.path,
          '/orders/CKB-89753/review',
        );
        expect(
          recordedRequests.last.headers['content-type'],
          contains('application/json'),
        );
        expect(
          recordedRequests.last.headers['Authorization'],
          'Bearer jwt-m3-token',
        );

        // 2. POST dengan foto -> multipart/form-data
        final createdWithPhoto = await service.createReview(
          'CKB-89753',
          rating: 5,
          comment: 'Sayurannya segar dan cepat sampai!',
          photo: ReviewPhotoUpload(
            bytes: _samplePngBytes,
            fileName: 'masakan.png',
          ),
        );
        expect(createdWithPhoto.photoUrl, '/uploads/reviews/review_89753.png');
        expect(recordedRequests.last.method, 'POST');
        expect(
          recordedRequests.last.headers['content-type'],
          contains('multipart/form-data'),
        );

        // 3. PUT dengan removePhoto=true -> JSON
        final updatedRemovePhoto = await service.updateReview(
          'CKB-89753',
          rating: 4,
          comment: 'Ubah ulasan tanpa foto.',
          removePhoto: true,
        );
        expect(updatedRemovePhoto.photoUrl, isNull);
        expect(recordedRequests.last.method, 'PUT');

        // 4. DELETE -> 204
        await service.deleteReview('CKB-89753');
        expect(recordedRequests.last.method, 'DELETE');
      },
    );
  });

  group('ReviewViewModel & OrderRepository M3-04 / M3-05', () {
    test('mendukung mode buat, ubah, validasi ukuran foto, dan hapus foto lama',
        () async {
      final apiService = FakeOrderApiService(
        orders: [_completedOrderDto()],
      );
      final orderRepo = OrderRepository(apiService: apiService);
      await orderRepo.fetchOrders();
      final order = orderRepo.getCachedOrders().first;

      // Mode buat baru dengan foto.
      final createVm = ReviewViewModel(
        order: order,
        orderRepository: orderRepo,
      );
      expect(createVm.isEditMode, isFalse);

      // Menolak foto > 5 MB.
      createVm.setPickedPhoto(
        ReviewPhotoUpload(
          bytes: Uint8List(ReviewViewModel.maxPhotoBytes + 1),
          fileName: 'terlalu_besar.jpg',
        ),
      );
      expect(createVm.pickedPhoto, isNull);
      expect(createVm.photoError, contains('5 MB'));

      // Menerima foto valid.
      createVm
        ..setRating(5)
        ..setPickedPhoto(
          ReviewPhotoUpload(bytes: _samplePngBytes, fileName: 'enak.png'),
        );
      await createVm.submitReviewCommand.execute('Enak banget dan segar!');
      final createRes = createVm.submitReviewCommand.result;
      expect(createRes, isA<Ok<Review>>());
      final createdReview = (createRes! as Ok<Review>).value;
      expect(createdReview.photoUrl, '/uploads/reviews/enak.png');

      // Mode edit: hapus foto lama -> photoUrl menjadi null.
      final orderWithReview = orderRepo.getCachedOrders().first;
      expect(orderWithReview.review?.photoUrl, '/uploads/reviews/enak.png');

      final editVm = ReviewViewModel(
        order: orderWithReview,
        orderRepository: orderRepo,
      );
      expect(editVm.isEditMode, isTrue);
      expect(editVm.activeExistingPhotoUrl, '/uploads/reviews/enak.png');

      editVm
        ..setRating(4)
        ..removePhoto();
      expect(editVm.hasPhoto, isFalse);

      await editVm.submitReviewCommand.execute('Komentar baru tanpa foto.');
      final editRes = editVm.submitReviewCommand.result;
      expect(editRes, isA<Ok<Review>>());
      expect((editRes! as Ok<Review>).value.photoUrl, isNull);
      expect((editRes as Ok<Review>).value.rating, 4);

      createVm.dispose();
      editVm.dispose();
    });

    test('Validators.reviewComment menerima komentar kosong hingga 500 karakter',
        () {
      expect(Validators.reviewComment(null), isNull);
      expect(Validators.reviewComment(''), isNull);
      expect(Validators.reviewComment('   '), isNull);
      expect(Validators.reviewComment('Enak!'), isNull);
      expect(Validators.reviewComment('a' * 500), isNull);
      expect(
        Validators.reviewComment('a' * 501),
        'Ulasan maksimal 500 karakter',
      );
    });

    test(
      'OrderStatusViewModel melengkapi imageUrl produk dari ItemRepository untuk pesanan server',
      () async {
        final orderRepo = OrderRepository(
          apiService: FakeOrderApiService(orders: [_completedOrderDto()]),
        );
        final itemRepo = ItemRepository();
        final vm = OrderStatusViewModel(
          orderRepository: orderRepo,
          itemRepository: itemRepo,
        );
        addTearDown(vm.dispose);

        await vm.loadOrders(forceReload: true);

        expect(vm.orders, hasLength(1));
        expect(
          vm.orders.first.items.first.item.imageUrl,
          isNotNull,
        );
        expect(
          vm.orders.first.items.first.item.imageUrl,
          startsWith('https://'),
        );
      },
    );
  });

  group('M3-02 Foreground FCM Auto-Refresh pada NotificationCoordinator', () {
    test(
      'pesan foreground order_status/order_confirmed/payment memicu auto-refresh OrderStatusViewModel, promo tidak',
      () async {
        final fcm = _StreamableFcmService();
        addTearDown(fcm.close);

        final countingOrders = _CountingOrderApiService(
          orders: [_completedOrderDto()],
        );
        final orderRepo = OrderRepository(apiService: countingOrders);
        final orderStatusVm = OrderStatusViewModel(orderRepository: orderRepo);
        final notifRepo = NotificationRepository(
          apiService: FakeNotificationApiService(),
        );
        final notifVm = NotificationViewModel(repository: notifRepo);
        final authRepo = AuthRepository(
          authApiService: FakeAuthApiService(),
          tokenStorage: FakeTokenStorage(),
          deviceApiService: FakeDeviceApiService(),
        );

        final coordinator = NotificationCoordinator(
          fcmService: fcm,
          authRepository: authRepo,
          notificationViewModel: notifVm,
          orderStatusViewModel: orderStatusVm,
        );
        addTearDown(coordinator.dispose);
        addTearDown(orderStatusVm.dispose);
        addTearDown(notifVm.dispose);

        await coordinator.init();

        // 1. order_status -> harus refresh pesanan.
        fcm.emitForeground(
          const RemoteMessage(
            data: {'type': 'order_status', 'relatedId': 'CKB-89753'},
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(countingOrders.fetchOrdersCount, 1);
        expect(orderStatusVm.orders.length, 1);

        // 2. order_confirmed -> harus refresh pesanan.
        fcm.emitForeground(
          const RemoteMessage(
            data: {'type': 'order_confirmed', 'relatedId': 'CKB-89753'},
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(countingOrders.fetchOrdersCount, 2);

        // 3. payment -> harus refresh pesanan.
        fcm.emitForeground(
          const RemoteMessage(
            data: {'type': 'payment', 'relatedId': 'CKB-89753'},
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(countingOrders.fetchOrdersCount, 3);

        // 4. promo -> TIDAK memicu refresh pesanan.
        fcm.emitForeground(
          const RemoteMessage(data: {'type': 'promo', 'relatedId': '1'}),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(countingOrders.fetchOrdersCount, 3);
      },
    );
  });

  group('Widget Test M3 (OrderStatusScreen, ReviewScreen, OrderDetailScreen)',
      () {
    testWidgets(
      'OrderStatusScreen menampilkan lonceng badge unreadCount, RefreshIndicator, tab Menu, dan foto + hapus ulasan',
      (tester) async {
        final countingOrders = _CountingOrderApiService(
          orders: [
            _completedOrderDto(
              review: ReviewApiModel(
                id: '9',
                rating: 5,
                comment: 'Sayurannya masih sangat segar dan lezat!',
                photoUrl: '/uploads/reviews/rev_9.png',
                createdAt: DateTime(2026, 12, 11, 12),
              ),
            ),
          ],
        );
        final orderRepo = OrderRepository(apiService: countingOrders);
        final notifService = FakeNotificationApiService();

        await tester.pumpWidget(
          MultiProvider(
            providers: buildAppProviders(
              orderRepository: orderRepo,
              notificationApiService: notifService,
              fcmService: const FakeFcmService(),
            ),
            child: MaterialApp(
              home: const OrderStatusScreen(),
              onGenerateRoute: AppRoutes.onGenerateRoute,
              onUnknownRoute: AppRoutes.onUnknownRoute,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Hanya 1 pesanan dari server (tidak tercampur 4 seed dummy).
        expect(find.text('Cah Kangkung Terasi'), findsOneWidget);

        // Lencana lonceng menampilkan unreadCount = 1.
        expect(
          find.byKey(const ValueKey('notifications-bell-button')),
          findsOneWidget,
        );
        expect(find.byType(RefreshIndicator), findsOneWidget);

        // Buka bottom sheet detail ulasan -> tampilkan foto ulasan.
        await tester.tap(find.text('Lihat Ulasan'));
        await tester.pumpAndSettle();

        expect(
          find.text('Sayurannya masih sangat segar dan lezat!'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('review-photo-preview')),
          findsOneWidget,
        );

        // Hapus ulasan lewat API -> tombol berubah kembali ke "Nilai".
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(countingOrders.deleteReviewCount, 1);
        expect(find.text('Nilai'), findsOneWidget);

        // Tap tombol lonceng -> membuka NotificationsScreen.
        await tester.tap(
          find.byKey(const ValueKey('notifications-bell-button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(NotificationsScreen), findsOneWidget);

        // Kembali lalu tap tab Menu -> membuka MenuCatalogScreen.
        Navigator.of(
          tester.element(find.byType(NotificationsScreen)),
        ).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Menu'));
        await tester.pumpAndSettle();
        expect(find.byType(MenuCatalogScreen), findsOneWidget);
      },
    );

    testWidgets(
      'ReviewScreen dapat memilih foto via bytes dan mengirim ulasan ke API',
      (tester) async {
        final orderRepo = OrderRepository(
          apiService: FakeOrderApiService(orders: [_completedOrderDto()]),
        );
        final sampleOrder = Order(
          id: 'CKB-89753',
          items: const [
            CartItem(
              item: Item(
                id: '2',
                title: 'Cah Kangkung Terasi',
                subtitle: 'Segar',
                description: 'Sayur segar',
                merchantName: 'Pasar Segar Bu Sari',
                category: 'Segar',
                price: 8500,
              ),
              quantity: 1,
            ),
          ],
          deliveryMethod: 'Diantar ke Alamat',
          deliveryAddress: 'Kost Bougenville No. 12, Padang',
          paymentMethod: 'QRIS/Saldo Digital',
          paymentStatus: 'paid',
          subtotal: 8500,
          deliveryFee: 5000,
          total: 13500,
          status: OrderStatus.selesai,
        );

        Review? poppedReview;
        await tester.pumpWidget(
          ChangeNotifierProvider<ReviewViewModel>(
            create: (_) => ReviewViewModel(
              order: sampleOrder,
              orderRepository: orderRepo,
            ),
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        poppedReview = await Navigator.push<Review>(
                          context,
                          MaterialPageRoute<Review>(
                            builder: (_) => ReviewScreen(
                              onPickPhoto: (_) async => ReviewPhotoUpload(
                                bytes: _samplePngBytes,
                                fileName: 'kangkung.png',
                              ),
                            ),
                          ),
                        );
                      },
                      child: const Text('Buka Form'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Form'));
        await tester.pumpAndSettle();

        expect(find.text('Tambahkan Foto'), findsOneWidget);
        expect(find.text('Foto Ulasan (Opsional)'), findsNothing);
        expect(find.text('0/500'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('review-star-5')));

        await tester.ensureVisible(
          find.byKey(const ValueKey('pick-photo-gallery')),
        );
        await tester.tap(find.byKey(const ValueKey('pick-photo-gallery')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('review-picked-photo')),
          findsOneWidget,
        );

        // Kirim ulasan tanpa mengisi teks komentar (komentar opsional).
        await tester.tap(find.text('Kirim Ulasan'));
        await tester.pumpAndSettle();

        expect(poppedReview, isNotNull);
        expect(poppedReview!.rating, 5);
        expect(poppedReview!.comment, '');
        expect(poppedReview!.photoUrl, '/uploads/reviews/kangkung.png');
      },
    );

    testWidgets('OrderDetailScreen menampilkan foto ulasan saat tersedia', (
      tester,
    ) async {
      final orderRepo = OrderRepository(
        apiService: FakeOrderApiService(
          orders: [
            _completedOrderDto(
              review: ReviewApiModel(
                id: '10',
                rating: 5,
                comment: 'Mantap sekali bahan masakannya!',
                photoUrl: '/uploads/reviews/detail_10.png',
                createdAt: DateTime(2026, 12, 11, 12),
              ),
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ...buildAppProviders(
              orderRepository: orderRepo,
              notificationApiService: FakeNotificationApiService(),
              fcmService: const FakeFcmService(),
            ),
            ChangeNotifierProvider<OrderDetailViewModel>(
              create: (_) => OrderDetailViewModel(
                orderCode: 'CKB-89753',
                orderRepository: orderRepo,
              ),
            ),
          ],
          child: const MaterialApp(home: OrderDetailScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text('Rating: 5/5'), findsOneWidget);
      expect(find.text('Mantap sekali bahan masakannya!'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('review-photo-preview')),
        findsOneWidget,
      );
    });
  });
}
