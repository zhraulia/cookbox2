import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nama_project/data/repositories/favorites_repository.dart';
import 'package:nama_project/data/services/api_client.dart';

import '../testing/fakes/fake_services.dart';

void main() {
  final menu = <String, dynamic>{
    'id': '1',
    'title': 'Ayam Geprek',
    'subtitle': 'Ayam dan nasi',
    'description': 'Menu ayam',
    'merchantName': 'Dapur Bu Tini',
    'category': 'Paket Masak',
    'price': 18000,
    'rating': 4.9,
  };

  test('GET /favorites memuat array objek menu lengkap', () async {
    final apiClient = ApiClient(
      tokenStorage: FakeTokenStorage(),
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/favorites');
        return http.Response(jsonEncode([menu]), 200);
      }),
      baseUrl: 'http://localhost:8080',
    );
    final repository = FavoritesRepository(apiClient: apiClient);

    final favorites = await repository.fetchFavorites();

    expect(favorites.single.id, '1');
    expect(repository.isFavorite('1'), isTrue);
  });

  test('PUT dan DELETE favorit memakai endpoint menuId', () async {
    final methods = <String>[];
    final paths = <String>[];
    final apiClient = ApiClient(
      tokenStorage: FakeTokenStorage(),
      httpClient: MockClient((request) async {
        methods.add(request.method);
        paths.add(request.url.path);
        return http.Response('', 204);
      }),
      baseUrl: 'http://localhost:8080',
    );
    final repository = FavoritesRepository(apiClient: apiClient);

    await repository.addFavorite('7');
    await repository.removeFavorite('7');

    expect(methods, ['PUT', 'DELETE']);
    expect(paths, ['/favorites/7', '/favorites/7']);
    expect(repository.isFavorite('7'), isFalse);
  });
}
