import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/model/cart_api_model.dart';
import 'package:nama_project/data/repositories/cart_repository.dart';
import 'package:nama_project/data/repositories/order_repository.dart';
import 'package:nama_project/domain/models/item.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/orders/view_models/cart_checkout_viewmodel.dart';
import 'package:nama_project/ui/orders/view_models/cart_viewmodel.dart';
import 'package:nama_project/ui/orders/widgets/cart_checkout_screen.dart';

import '../testing/fakes/fake_services.dart';

const _testItem = Item(
  id: 'cart-test-item',
  title: 'Paket Ayam',
  subtitle: 'Paket masak',
  description: 'Paket ayam untuk diuji.',
  merchantName: 'Dapur Uji',
  category: 'Paket Masak',
  price: 18000,
);

const _otherItem = Item(
  id: 'cart-test-item-2',
  title: 'Sayur Segar',
  subtitle: 'Segar',
  description: 'Sayur untuk diuji.',
  merchantName: 'Toko Lain',
  category: 'Segar',
  price: 8000,
);

CartItemApiModel _apiModelFor(Item item) => CartItemApiModel(
  menuId: item.id,
  umkmId: item.merchantName == 'Dapur Uji' ? '1' : '2',
  title: item.title,
  subtitle: item.subtitle,
  merchantName: item.merchantName,
  imageUrl: item.imageUrl,
  price: item.price ?? 0,
  quantity: 1,
);

CartViewModel _cartWithCatalog(List<Item> items) {
  final cartApi = FakeCartApiService(
    menuCatalog: items.map(_apiModelFor).toList(),
  );
  return CartViewModel(
    cartRepository: CartRepository(apiService: cartApi),
  );
}

Future<void> _checkoutPickupWithQris(
  WidgetTester tester,
  CartViewModel cart,
  String merchantName,
) async {
  final orderRepo = OrderRepository(apiService: FakeOrderApiService());

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ...buildAppProviders(
          cartViewModel: cart,
          orderRepository: orderRepo,
          notificationApiService: FakeNotificationApiService(),
          fcmService: const FakeFcmService(),
        ),
        ChangeNotifierProvider<CartCheckoutViewModel>(
          create: (_) => CartCheckoutViewModel(orderRepository: orderRepo),
        ),
      ],
      child: MaterialApp(
        home: CartCheckoutScreen(merchantName: merchantName),
        onGenerateRoute: AppRoutes.onGenerateRoute,
        onUnknownRoute: AppRoutes.onUnknownRoute,
      ),
    ),
  );

  await tester.tap(find.text('Ambil Sendiri'));
  await tester.pumpAndSettle();

  await tester.scrollUntilVisible(
    find.text('QRIS/Saldo Digital'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('QRIS/Saldo Digital'));
  await tester.pump();
  await tester.tap(find.text('Konfirmasi Pesanan (Rp 18.000)'));
  await tester.pumpAndSettle();
}

void main() {
  test('memuat keranjang kosong dari server', () async {
    final service = FakeCartApiService();
    final cart = CartViewModel(
      cartRepository: CartRepository(apiService: service),
    );

    await cart.loadCart();

    expect(service.fetchCartCalls, 1);
    expect(cart.items, isEmpty);
  });

  test('menambah item keranjang melalui service', () async {
    final cart = _cartWithCatalog([_testItem]);

    await cart.addItem(_testItem);
    expect(cart.items.single.quantity, 1);
    expect(cart.items.single.item.id, _testItem.id);
  });

  test('menambah item yang sama menaikkan jumlahnya', () async {
    final cart = _cartWithCatalog([_testItem]);

    await cart.addItem(_testItem);
    await cart.addItem(_testItem);

    expect(cart.totalQuantity, 2);
    expect(cart.subtotalPrice, 36000);
    expect(() => cart.items.clear(), throwsUnsupportedError);
  });

  test('mengubah jumlah item lewat service', () async {
    final service = FakeCartApiService(
      initialItems: [_apiModelFor(_testItem).copyWith(quantity: 2)],
    );
    final cart = CartViewModel(
      cartRepository: CartRepository(apiService: service),
    );
    await cart.loadCart();

    await cart.decreaseQuantity(_testItem.id);
    await cart.increaseQuantity(_testItem.id);
    expect(service.updateQuantityCalls, 2);
    expect(cart.items.single.quantity, 2);
  });

  test('menghapus item keranjang melalui service', () async {
    final service = FakeCartApiService(
      initialItems: [_apiModelFor(_testItem)],
    );
    final cart = CartViewModel(
      cartRepository: CartRepository(apiService: service),
    );
    await cart.loadCart();

    await cart.removeItem(_testItem.id);
    expect(service.deletedMenuIds, [_testItem.id]);
    expect(cart.items, isEmpty);
  });

  test('clearMerchant hanya menghapus item milik satu UMKM', () async {
    final cart = _cartWithCatalog([_testItem, _otherItem]);
    await cart.addItem(_testItem);
    await cart.addItem(_otherItem);

    expect(cart.itemsFor('Dapur Uji').length, 1);
    expect(cart.subtotalFor('Toko Lain'), 8000);

    await cart.clearMerchant('Dapur Uji');

    expect(cart.itemsFor('Dapur Uji'), isEmpty);
    expect(cart.itemsFor('Toko Lain').length, 1);
  });

  testWidgets('checkout confirms an order and clears the cart', (tester) async {
    final cart = _cartWithCatalog([_testItem]);
    await cart.addItem(_testItem);

    await _checkoutPickupWithQris(tester, cart, 'Dapur Uji');

    expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
    expect(find.text('QRIS/Saldo Digital'), findsOneWidget);
    expect(find.text('Rp 18.000'), findsWidgets);
    expect(cart.items, isEmpty);
  });

  testWidgets('checkout hanya menghapus item UMKM yang dicheckout', (
    tester,
  ) async {
    final service = FakeCartApiService(
      menuCatalog: [_apiModelFor(_testItem), _apiModelFor(_otherItem)],
    );
    final cart = CartViewModel(
      cartRepository: CartRepository(apiService: service),
    );
    await cart.addItem(_testItem);
    await cart.addItem(_otherItem);

    await _checkoutPickupWithQris(tester, cart, 'Dapur Uji');

    expect(find.text('Pesanan Berhasil Dibuat!'), findsOneWidget);
    expect(cart.itemsFor('Dapur Uji'), isEmpty);
    expect(cart.itemsFor('Toko Lain').length, 1);
    expect(service.deletedMenuIds, [_testItem.id]);
  });

  testWidgets('empty cart shows empty view without checkout form', (
    tester,
  ) async {
    final orderRepo = OrderRepository(apiService: FakeOrderApiService());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...buildAppProviders(
            orderRepository: orderRepo,
            notificationApiService: FakeNotificationApiService(),
            fcmService: const FakeFcmService(),
          ),
          ChangeNotifierProvider<CartCheckoutViewModel>(
            create: (_) => CartCheckoutViewModel(orderRepository: orderRepo),
          ),
        ],
        child: const MaterialApp(
          home: CartCheckoutScreen(merchantName: 'Dapur Uji'),
        ),
      ),
    );

    expect(
      find.text('Tidak ada item dari Dapur Uji di keranjang'),
      findsOneWidget,
    );
    expect(find.text('Pilihan Pengantaran'), findsNothing);
    expect(find.textContaining('Konfirmasi Pesanan'), findsNothing);
  });
}
