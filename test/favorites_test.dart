import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nama_project/config/dependencies.dart';
import 'package:nama_project/data/repositories/item_repository.dart';
import 'package:nama_project/routing/app_routes.dart';
import 'package:nama_project/ui/catalog/view_models/home_viewmodel.dart';
import 'package:nama_project/ui/catalog/widgets/home_screen.dart';

import '../testing/fakes/fake_services.dart';

void main() {
  testWidgets('menu dapat disimpan dan dihapus dari daftar favorit', (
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

    await tester.tap(find.byKey(const ValueKey('favorite-1')));
    await tester.pump();
    expect(find.byTooltip('Hapus dari favorit'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('favorites-page-link')));
    await tester.pumpAndSettle();
    expect(find.text('Menu Favorit Anda'), findsOneWidget);
    expect(find.text('Ayam Geprek Sambal Korek'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('favorite-menu-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('detail-favorite')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('detail-back')));
    await tester.pumpAndSettle();

    expect(find.text('Menu Favorit Anda'), findsOneWidget);
    expect(find.text('Ayam Geprek Sambal Korek'), findsNothing);
    expect(
      find.text(
        'Belum ada menu favorit. Tekan ikon hati untuk menyimpan menu.',
      ),
      findsOneWidget,
    );
  });
}
