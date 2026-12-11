import 'package:flutter/foundation.dart';

import '../../../data/repositories/item_repository.dart';
import '../../../domain/models/item.dart';

/// ViewModel untuk layar Daftar Menu (`MenuCatalogScreen`) beserta filter rating.
class MenuCatalogViewModel extends ChangeNotifier {
  MenuCatalogViewModel({required this._itemRepository});

  static const List<double> ratingFilters = [4.8, 4.5];

  final ItemRepository _itemRepository;

  double? _minimumRating;

  double? get minimumRating => _minimumRating;

  List<Item> get items {
    final allItems = _itemRepository.getCachedItems();
    if (_minimumRating == null) return allItems;
    return allItems.where((item) => item.rating >= _minimumRating!).toList();
  }

  void setMinimumRating(double? rating) {
    if (_minimumRating == rating) return;
    _minimumRating = rating;
    notifyListeners();
  }
}
