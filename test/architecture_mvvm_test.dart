import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:nama_project/data/repositories/faq_repository.dart';
import 'package:nama_project/data/repositories/location_repository.dart';
import 'package:nama_project/data/repositories/order_repository.dart';
import 'package:nama_project/data/repositories/promo_repository.dart';
import 'package:nama_project/data/repositories/umkm_repository.dart';
import 'package:nama_project/data/services/location_service.dart';
import 'package:nama_project/domain/models/promo_preference.dart';
import 'package:nama_project/ui/umkm/view_models/umkm_list_viewmodel.dart';
import 'package:nama_project/utils/command.dart';
import 'package:nama_project/utils/result.dart';

import '../testing/fakes/fake_services.dart';

void main() {
  group('Command & Result pattern', () {
    test('Command0 mengelola state running, completed, dan result', () async {
      final command = Command0<String>(() async => const Result.ok('berhasil'));

      expect(command.running, isFalse);
      expect(command.completed, isFalse);

      await command.execute();

      expect(command.running, isFalse);
      expect(command.completed, isTrue);
      expect(command.error, isFalse);
      expect((command.result! as Ok<String>).value, 'berhasil');
    });

    test('Command1 menangkap error dengan aman tanpa melempar', () async {
      final command = Command1<int, int>(
        (value) async => Result.error(Exception('nilai $value salah')),
      );

      await command.execute(42);

      expect(command.error, isTrue);
      expect(command.errorMessage, 'nilai 42 salah');
    });
  });

  group('Isolasi Repository & ViewModel MVVM', () {
    test('FaqRepository mengembalikan FaqItem pure Dart tanpa Material', () {
      final repo = FaqRepository();
      final faqs = repo.getFaqs();
      expect(faqs, isNotEmpty);
      expect(faqs.first.iconName, 'shopping_bag_outlined');
      expect(faqs.first.colorHex, '#FF9800');
    });

    test('OrderRepository bekerja mandiri tanpa dependensi ItemRepository', () {
      final repo = OrderRepository(
        apiService: FakeOrderApiService(),
        includeSeedOrders: true,
      );
      expect(repo.getCachedOrders(), isNotEmpty);

      final prodRepo = OrderRepository(apiService: FakeOrderApiService());
      expect(prodRepo.includeSeedOrders, isFalse);
      expect(prodRepo.getCachedOrders(), isEmpty);
    });

    test(
      'UmkmListViewModel memuat, memfilter, dan menyimpan preferensi promo secara terisolasi',
      () async {
        final umkmRepo = UmkmRepository();
        final promoRepo = PromoRepository();
        final locationRepo = LocationRepository(
          locationService: LocationService(httpClient: http.Client()),
        );
        final viewModel = UmkmListViewModel(
          umkmRepository: umkmRepo,
          promoRepository: promoRepo,
          locationRepository: locationRepo,
        );

        await viewModel.loadUmkmCommand.execute();
        expect(viewModel.umkmList.length, 5);
        expect(viewModel.matchingPromosCount, 0);

        final target = viewModel.umkmList.first;
        final outcome = await viewModel.savePromoPreference(
          target,
          const PromoPreference(
            types: [PromoPreference.discount],
            minDiscount: 20,
          ),
        );

        expect(outcome.umkm.isFollowing, isTrue);
        expect(outcome.firstMatchingPromo, isNotNull);
        expect(viewModel.matchingPromosCount, 1);

        viewModel.setSelectedCategory(UmkmListViewModel.followedFilter);
        expect(viewModel.filteredUmkm.length, 1);

        await viewModel.unfollowUmkm(target.id);
        expect(viewModel.filteredUmkm, isEmpty);
      },
    );
  });
}
