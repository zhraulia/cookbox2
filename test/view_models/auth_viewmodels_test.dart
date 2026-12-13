import 'package:flutter_test/flutter_test.dart';

import 'package:nama_project/data/model/auth_api_model.dart';
import 'package:nama_project/data/repositories/auth_repository.dart';
import 'package:nama_project/data/repositories/cart_repository.dart';
import 'package:nama_project/data/services/api_client.dart';
import 'package:nama_project/domain/models/item.dart';
import 'package:nama_project/ui/auth/view_models/login_viewmodel.dart';
import 'package:nama_project/ui/auth/view_models/session_check_viewmodel.dart';

import '../../testing/fakes/fake_services.dart';

class _ErrorAuthApiService extends FakeAuthApiService {
  _ErrorAuthApiService({required this.statusCode, required this.message});

  final int statusCode;
  final String message;

  @override
  Future<AuthResponseApiModel> login({
    required String phoneNumber,
    required String password,
  }) async {
    throw ApiException(
      statusCode: statusCode,
      code: 'AUTH_ERROR',
      message: message,
    );
  }

  @override
  Future<AuthUserApiModel> me() async {
    throw ApiException(
      statusCode: statusCode,
      code: 'AUTH_ERROR',
      message: message,
    );
  }
}

void main() {
  group('LoginViewModel', () {
    test('login sukses menyimpan currentUser dan token', () async {
      final tokenStorage = FakeTokenStorage();
      final authRepo = AuthRepository(
        authApiService: FakeAuthApiService(),
        tokenStorage: tokenStorage,
        deviceApiService: FakeDeviceApiService(),
      );
      final vm = LoginViewModel(
        authRepository: authRepo,
        cartRepository: CartRepository(apiService: FakeCartApiService()),
      );

      expect(vm.obscurePassword, isTrue);
      vm.togglePasswordVisibility();
      expect(vm.obscurePassword, isFalse);

      final ok = await vm.login(phone: '8123456789', password: 'password123');
      expect(ok, isTrue);
      expect(vm.currentUser?.name, 'Pengguna Uji');
      expect(await tokenStorage.readToken(), 'fake-jwt-token');

      await vm.logout();
      expect(vm.currentUser, isNull);
      expect(await tokenStorage.readToken(), isNull);
    });

    test('logout mengosongkan keranjang', () async {
<<<<<<< HEAD
      final cartRepository =
          CartRepository(
            apiService: FakeCartApiService(
              menuCatalog: [
                const CartItemApiModel(
                  menuId: 'item-logout',
                  umkmId: 'umkm-uji',
                  title: 'Menu uji',
                  merchantName: 'UMKM Uji',
                  price: 10000,
                  quantity: 0,
                ),
              ],
            ),
          )..addItem(
            const Item(
              id: 'item-logout',
              title: 'Menu uji',
              subtitle: 'Menu',
              description: 'Menu untuk menguji logout.',
              merchantName: 'UMKM Uji',
              category: 'Uji',
            ),
          );
=======
      final cartRepository = CartRepository(
        apiService: FakeCartApiService(),
      )
        ..addItem(
          const Item(
            id: 'item-logout',
            title: 'Menu uji',
            subtitle: 'Menu',
            description: 'Menu untuk menguji logout.',
            merchantName: 'UMKM Uji',
            category: 'Uji',
          ),
        );
>>>>>>> origin/main
      final authRepo = AuthRepository(
        authApiService: FakeAuthApiService(),
        tokenStorage: FakeTokenStorage(),
        deviceApiService: FakeDeviceApiService(),
      );
      final vm = LoginViewModel(
        authRepository: authRepo,
        cartRepository: cartRepository,
      );

      await vm.logout();

      expect(cartRepository.getItems(), isEmpty);
    });

    test('login gagal menyimpan errorMessage dan clearError menghapusnya',
        () async {
      final authRepo = AuthRepository(
        authApiService: _ErrorAuthApiService(
          statusCode: 401,
          message: 'Nomor HP atau password salah.',
        ),
        tokenStorage: FakeTokenStorage(),
        deviceApiService: FakeDeviceApiService(),
      );
      final vm = LoginViewModel(
        authRepository: authRepo,
        cartRepository: CartRepository(apiService: FakeCartApiService()),
      );

      final ok = await vm.login(phone: '8123456789', password: 'salah');
      expect(ok, isFalse);
      expect(vm.errorMessage, 'Nomor HP atau password salah.');

      vm.clearError();
      expect(vm.errorMessage, isNull);
    });
  });

  group('SessionCheckViewModel', () {
    test('tanpa token menghasilkan outcome unauthenticated', () async {
      final authRepo = AuthRepository(
        authApiService: FakeAuthApiService(),
        tokenStorage: FakeTokenStorage(),
        deviceApiService: FakeDeviceApiService(),
      );
      final vm = SessionCheckViewModel(authRepository: authRepo);

      await vm.checkSessionCommand.execute();
      expect(vm.outcome, SessionCheckOutcome.unauthenticated);
    });

    test('dengan token valid menghasilkan outcome authenticated', () async {
      final tokenStorage = FakeTokenStorage();
      await tokenStorage.saveToken('valid-jwt');
      final authRepo = AuthRepository(
        authApiService: FakeAuthApiService(),
        tokenStorage: tokenStorage,
        deviceApiService: FakeDeviceApiService(),
      );
      final vm = SessionCheckViewModel(authRepository: authRepo);

      await vm.checkSessionCommand.execute();
      expect(vm.outcome, SessionCheckOutcome.authenticated);
      expect(vm.authenticatedUser?.id, '1');
    });

    test('401 dari /auth/me menghapus token dan menjadi unauthenticated',
        () async {
      final tokenStorage = FakeTokenStorage();
      await tokenStorage.saveToken('expired-jwt');
      final authRepo = AuthRepository(
        authApiService: _ErrorAuthApiService(
          statusCode: 401,
          message: 'Token kedaluwarsa.',
        ),
        tokenStorage: tokenStorage,
        deviceApiService: FakeDeviceApiService(),
      );
      final vm = SessionCheckViewModel(authRepository: authRepo);

      await vm.checkSessionCommand.execute();
      expect(vm.outcome, SessionCheckOutcome.unauthenticated);
      expect(await tokenStorage.readToken(), isNull);
    });
  });
}
