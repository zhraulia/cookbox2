import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/data/api_client.dart';
import 'package:nama_project/data/order_service.dart';
import 'package:nama_project/models/auth_user.dart';
import 'package:nama_project/models/cart_item.dart';
import 'package:nama_project/models/item.dart';
import 'package:nama_project/models/order.dart';
import 'package:nama_project/providers/login_provider.dart';
import 'package:nama_project/routes/app_routes.dart';
import 'package:nama_project/screens/order_detail_screen.dart';
import 'package:nama_project/services/push_notification_service.dart';

/// OrderService palsu untuk menguji OrderDetailScreen tanpa jaringan.
class FakeDetailOrderService extends OrderService {
  @override
  Future<Order> fetchOrder(String kode) async {
    if (kode != 'CKB-91642') {
      throw const ApiException(
        statusCode: 404,
        code: 'NOT_FOUND',
        message: 'Pesanan tidak ditemukan.',
      );
    }

    return Order(
      id: 'CKB-91642',
      items: const [
        CartItem(
          item: Item(
            id: '1',
            title: 'Ayam Geprek Sambal Korek',
            subtitle: '',
            description: '',
            merchantName: 'Dapur Bu Tini',
            category: 'Paket Masak',
            price: 18000,
          ),
          quantity: 2,
        ),
        CartItem(
          item: Item(
            id: '2',
            title: 'Es Teh Manis',
            subtitle: '',
            description: '',
            merchantName: 'Dapur Bu Tini',
            category: 'Segar',
            price: 5000,
          ),
          quantity: 1,
        ),
      ],
      deliveryMethod: 'Diantar ke Alamat',
      deliveryAddress: 'Kost Bougenville No. 12, Padang',
      paymentMethod: 'QRIS/Saldo Digital',
      paymentStatus: 'unpaid',
      subtotal: 41000,
      deliveryFee: 5000,
      total: 46000,
      status: OrderStatus.dikemas,
    );
  }
}

void main() {
  testWidgets('OrderDetailScreen menampilkan seluruh item, rincian biaya, dan status bayar',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailScreen(
          orderCode: 'CKB-91642',
          orderService: FakeDetailOrderService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('#CKB-91642'), findsOneWidget);
    expect(find.text('Ayam Geprek Sambal Korek'), findsOneWidget);
    expect(find.text('Es Teh Manis'), findsOneWidget);
    expect(find.text('Belum Dibayar'), findsOneWidget);
    expect(find.text('Rp 41.000'), findsOneWidget);
    expect(find.text('Rp 5.000'), findsWidgets);
    expect(find.text('Rp 46.000'), findsOneWidget);
  });

  testWidgets('OrderDetailScreen menampilkan pesan saat pesanan 404 tidak ditemukan',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OrderDetailScreen(
          orderCode: 'CKB-00000',
          orderService: FakeDetailOrderService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesanan tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('handleNotificationTap membuka OrderDetailScreen saat sudah login',
      (tester) async {
    final loginProvider = LoginProvider()
      ..setUser(
        const AuthUser(
          id: '3',
          name: 'Pengguna Uji',
          phoneNumber: '+628123450001',
        ),
      );

    await tester.pumpWidget(
      ChangeNotifierProvider<LoginProvider>.value(
        value: loginProvider,
        child: MaterialApp(
          navigatorKey: appNavigatorKey,
          home: const Scaffold(body: Text('Beranda')),
          onGenerateRoute: AppRoutes.onGenerateRoute,
          onUnknownRoute: AppRoutes.onUnknownRoute,
        ),
      ),
    );

    handleNotificationTap(const {
      'type': 'order_confirmed',
      'relatedId': 'CKB-91642',
      'notificationId': '10',
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(OrderDetailScreen), findsOneWidget);
    expect(find.text('Detail Pesanan CKB-91642'), findsOneWidget);
  });
}
