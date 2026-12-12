import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/repositories/item_repository.dart';
import 'package:nama_project/data/services/api_client.dart';
import 'package:nama_project/domain/models/item.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/catalog/view_models/home_viewmodel.dart';
import 'package:nama_project/ui/catalog/widgets/detail_menu_screen.dart';
import 'package:nama_project/ui/catalog/widgets/home_screen.dart';

import '../testing/fakes/fake_services.dart';

void main() {
  const item = Item(
    id: 'test',
    title: 'Ayam Geprek Sambal Korek',
    subtitle: 'Ayam, sambal korek, nasi',
    description: 'Paket ayam geprek dengan sambal korek.',
    merchantName: 'Dapur Bu Tini',
    category: 'Paket Masak',
    price: 18000,
    ingredients: ['Ayam', 'Cabai rawit', 'Bawang putih', 'Nasi'],
    cookingDuration: '25 menit',
    recipeSteps: ['Goreng ayam hingga matang.', 'Sajikan bersama sambal.'],
  );

  testWidgets('detail menu menampilkan bahan, resep, dan tombol favorit', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: buildAppProviders(
          notificationApiService: FakeNotificationApiService(),
          fcmService: const FakeFcmService(),
        ),
        child: const MaterialApp(home: DetailMenuScreen(item: item)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detail Menu'), findsOneWidget);
    expect(find.text(item.title), findsOneWidget);
    expect(find.text(item.merchantName), findsOneWidget);
    expect(find.text('Komposisi bahan'), findsOneWidget);
    expect(find.text('Ayam'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Resep'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Resep'), findsOneWidget);
    expect(find.text('Goreng ayam hingga matang.'), findsOneWidget);
    expect(find.text('25 menit'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('detail-favorite')));
    await tester.pump();
    expect(find.byTooltip('Hapus dari favorit'), findsOneWidget);
  });

  testWidgets('menu dari katalog membuka detail menu yang dipilih', (
    tester,
  ) async {
    final itemRepository = ItemRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ...buildAppProviders(
            itemRepository: itemRepository,
            notificationApiService: FakeNotificationApiService(),
            fcmService: const FakeFcmService(),
          ),
          ChangeNotifierProvider<HomeViewModel>(
            create: (_) => HomeViewModel(itemRepository: itemRepository),
          ),
        ],
        child: MaterialApp(
          home: const HomeScreen(),
          onGenerateRoute: AppRoutes.onGenerateRoute,
          onUnknownRoute: AppRoutes.onUnknownRoute,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    final selectedMenu = find.text('Ayam Geprek Sambal Korek').first;
    await tester.ensureVisible(selectedMenu);
    await tester.tap(selectedMenu);
    await tester.pumpAndSettle();

    expect(find.text('Detail Menu'), findsOneWidget);
    expect(find.text('Ayam Geprek Sambal Korek'), findsOneWidget);
    expect(find.text('Dapur Bu Tini'), findsOneWidget);
    expect(find.text('Komposisi bahan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Resep'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Resep'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('detail-back')));
    await tester.pumpAndSettle();
    // Layout Home sekarang responsif; kartu yang berada di luar viewport
    // dapat belum dibangun oleh sliver saat kembali dari detail.
    expect(find.text('Ayam Geprek Sambal Korek'), findsAtLeastNWidgets(1));
  });

  testWidgets('detail menu mengambil data dari API berdasarkan ID', (
    tester,
  ) async {
    final apiClient = ApiClient(
      tokenStorage: FakeTokenStorage(),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/menus/7');
        return http.Response(
          jsonEncode({
            'id': '7',
            'title': 'Menu dari API',
            'subtitle': 'Bahan segar',
            'description': 'Detail dari server.',
            'merchantName': 'UMKM Uji',
            'category': 'Segar',
            'price': 12000,
            'rating': 4.8,
            'ingredients': ['Sayur'],
            'cookingDuration': '15 menit',
            'recipeSteps': ['Masak hingga matang.'],
          }),
          200,
        );
      }),
      baseUrl: 'http://platform.test',
    );
    final itemRepository = ItemRepository(platformApiClient: apiClient);

    await tester.pumpWidget(
      MultiProvider(
        providers: buildAppProviders(
          itemRepository: itemRepository,
          notificationApiService: FakeNotificationApiService(),
          fcmService: const FakeFcmService(),
        ),
        child: MaterialApp(
          home: RemoteDetailMenuScreen(
            menuId: '7',
            itemRepository: itemRepository,
          ),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Menu dari API'), findsOneWidget);
    expect(find.text('UMKM Uji'), findsOneWidget);
    expect(find.text('Sayur'), findsOneWidget);
  });

  testWidgets('detail menu mengambil data dari API berdasarkan ID', (
    tester,
  ) async {
    final apiClient = ApiClient(
      tokenStorage: FakeTokenStorage(),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/menus/7');
        return http.Response(
          jsonEncode({
            'id': '7',
            'title': 'Menu dari API',
            'subtitle': 'Bahan segar',
            'description': 'Detail dari server.',
            'merchantName': 'UMKM Uji',
            'category': 'Segar',
            'price': 12000,
            'rating': 4.8,
            'ingredients': ['Sayur'],
            'cookingDuration': '15 menit',
            'recipeSteps': ['Masak hingga matang.'],
          }),
          200,
        );
      }),
      baseUrl: 'http://platform.test',
    );
    final itemRepository = ItemRepository(platformApiClient: apiClient);

    await tester.pumpWidget(
      MultiProvider(
        providers: buildAppProviders(
          itemRepository: itemRepository,
          notificationApiService: FakeNotificationApiService(),
          fcmService: const FakeFcmService(),
        ),
        child: MaterialApp(
          home: RemoteDetailMenuScreen(
            menuId: '7',
            itemRepository: itemRepository,
          ),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Menu dari API'), findsOneWidget);
    expect(find.text('UMKM Uji'), findsOneWidget);
    expect(find.text('Sayur'), findsOneWidget);
  });
}
