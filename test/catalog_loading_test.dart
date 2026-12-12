import 'package:flutter_test/flutter_test.dart';

import 'package:nama_project/data/repositories/item_repository.dart';
import 'package:nama_project/domain/models/item.dart';
import 'package:nama_project/ui/catalog/view_models/home_viewmodel.dart';

class _FailingItemRepository extends ItemRepository {
  @override
  Future<List<Item>> fetchItems() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    throw Exception('Server katalog tidak tersedia.');
  }
}

void main() {
  test('HomeViewModel menampilkan loading lalu error saat API gagal', () async {
    final viewModel = HomeViewModel(itemRepository: _FailingItemRepository());

    final pending = viewModel.loadItemsCommand.execute();
    expect(viewModel.isLoading, isTrue);

    await pending;

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.hasError, isTrue);
    expect(viewModel.errorMessage, 'Server katalog tidak tersedia.');
    viewModel.dispose();
  });
}
