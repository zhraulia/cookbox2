import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nama_project/data/repositories/item_repository.dart';
import 'package:nama_project/data/services/api_client.dart';

import '../testing/fakes/fake_services.dart';

void main() {
  test('ItemRepository mengambil kategori dari GET /categories', () async {
    final apiClient = ApiClient(
      tokenStorage: FakeTokenStorage(),
      httpClient: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/categories');
        return http.Response(
          jsonEncode([
            {'id': '1', 'name': 'Paket Masak'},
            {'id': '2', 'name': 'Segar'},
          ]),
          200,
        );
      }),
      baseUrl: 'http://platform.test',
    );

    final categories = await ItemRepository(platformApiClient: apiClient)
        .fetchCategories();

    expect(categories, ['Paket Masak', 'Segar']);
  });
}
