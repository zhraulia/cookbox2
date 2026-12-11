import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:nama_project/data/repositories/faq_repository.dart';
import 'package:nama_project/data/repositories/favorites_repository.dart';
import 'package:nama_project/data/repositories/item_repository.dart';
import 'package:nama_project/data/repositories/location_repository.dart';
import 'package:nama_project/data/repositories/promo_repository.dart';
import 'package:nama_project/data/repositories/umkm_repository.dart';
import 'package:nama_project/data/services/location_service.dart';
import 'package:nama_project/domain/models/promo_preference.dart';
import 'package:nama_project/domain/models/umkm.dart';
import 'package:nama_project/ui/catalog/view_models/favorites_viewmodel.dart';
import 'package:nama_project/ui/catalog/view_models/home_viewmodel.dart';
import 'package:nama_project/ui/catalog/view_models/menu_catalog_viewmodel.dart';
import 'package:nama_project/ui/support/view_models/add_report_viewmodel.dart';
import 'package:nama_project/ui/support/view_models/support_viewmodel.dart';
import 'package:nama_project/ui/umkm/view_models/promo_notification_viewmodel.dart';
import 'package:nama_project/ui/umkm/view_models/promo_preference_viewmodel.dart';
import 'package:nama_project/ui/umkm/view_models/umkm_detail_viewmodel.dart';
import 'package:nama_project/utils/result.dart';

void main() {
  group('Catalog ViewModels', () {
    test('HomeViewModel memuat menu dan memfilter teks + multi-kategori',
        () async {
      final vm = HomeViewModel(itemRepository: ItemRepository());
      await vm.loadItemsCommand.execute();

      expect(vm.items.length, 4);
      vm.setSearchQuery('kangkung');
      expect(vm.filteredItems.length, 1);

      vm.setSearchQuery('');
      vm.setSelectedCategories({'Paket Masak', 'Segar'});
      expect(vm.filteredItems.length, 2);
    });

    test('MenuCatalogViewModel memfilter rating dan FavoritesViewModel toggle',
        () {
      final itemRepo = ItemRepository();
      final catalogVm = MenuCatalogViewModel(itemRepository: itemRepo);
      expect(catalogVm.items.length, 4);
      catalogVm.setMinimumRating(4.8);
      expect(catalogVm.items.length, 2);

      final favVm = FavoritesViewModel(
        favoritesRepository: FavoritesRepository(),
        itemRepository: itemRepo,
      );
      expect(favVm.favoriteItems, isEmpty);
      favVm.toggle('1');
      expect(favVm.isFavorite('1'), isTrue);
      expect(favVm.favoriteItems.length, 1);
    });
  });

  group('UMKM ViewModels', () {
    const sampleUmkm = Umkm(
      id: 'umkm-1',
      name: 'Dapur Bu Tini',
      description: 'Paket masak',
      category: 'Paket Masak',
      rating: 4.9,
    );

    test('UmkmDetailViewModel memuat menu milik UMKM', () async {
      final vm = UmkmDetailViewModel(
        umkm: sampleUmkm,
        itemRepository: ItemRepository(),
        locationRepository: LocationRepository(
          locationService: LocationService(httpClient: http.Client()),
        ),
      );

      await vm.loadMenusCommand.execute();
      expect(vm.menus.length, 1);
      expect(vm.menus.first.merchantName, 'Dapur Bu Tini');
    });

    test('PromoPreferenceViewModel memvalidasi jenis dan mengabaikan diskon saat non-Diskon',
        () async {
      final vm = PromoPreferenceViewModel(umkm: sampleUmkm);
      expect(vm.validateTypes(), isFalse);

      vm.toggleType('Produk Baru', true);
      expect(vm.validateTypes(), isTrue);

      await vm.submitCommand.execute('30');
      final res = vm.submitCommand.result;
      expect(res, isA<Ok<PromoPreference>>());
      final pref = (res! as Ok<PromoPreference>).value;
      expect(pref.types, ['Produk Baru']);
      expect(pref.minDiscount, isNull);
    });

    test('PromoNotificationViewModel memuat inbox, markAsRead, dan dismiss',
        () async {
      final umkmRepo = UmkmRepository();
      umkmRepo.setPromo(
        'umkm-1',
        const PromoPreference(
          types: [PromoPreference.discount, 'Produk Baru'],
          minDiscount: 20,
        ),
      );
      final vm = PromoNotificationViewModel(
        umkmRepository: umkmRepo,
        promoRepository: PromoRepository(),
      );

      await vm.loadPromosCommand.execute();
      expect(vm.inbox.length, 2);
      vm.dismiss(vm.inbox.first.promo.id);
      expect(vm.inbox.length, 1);
    });
  });

  group('Support ViewModels', () {
    test('SupportViewModel & AddReportViewModel mengelola FAQ dan laporan baru',
        () async {
      final faqRepo = FaqRepository();
      final supportVm = SupportViewModel(faqRepository: faqRepo);
      expect(supportVm.displayedFaqs.length, 3);
      supportVm.toggleShowAllFaq();
      expect(supportVm.displayedFaqs.length, 4);

      final addVm = AddReportViewModel(
        faqRepository: faqRepo,
        initialCategory: 'Pembayaran',
      );
      await addVm.submitReportCommand.execute((
        title: 'Pembayaran gagal terverifikasi',
        description: 'Saldo sudah terpotong tetapi status pesanan masih unpaid.',
      ));
      expect(addVm.submitReportCommand.completed, isTrue);
      supportVm.refreshReports();
      expect(supportVm.reportHistory.length, 2);
    });
  });
}
