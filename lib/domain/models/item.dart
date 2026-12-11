import '../../utils/formatters.dart';

/// Model domain satu menu/paket bahan masak.
class Item {
  const Item({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.merchantName,
    required this.category,
    this.imageUrl,
    this.price,
    this.rating = 4.9,
    this.ingredients = const [],
    this.cookingDuration,
    this.recipeSteps = const [],
  });

  final String id;
  final String title;
  final String subtitle;
  final String description;
  final String merchantName;
  final String category;
  final String? imageUrl;
  final int? price;
  final double rating;
  final List<String> ingredients;
  final String? cookingDuration;
  final List<String> recipeSteps;

  String get priceLabel => AppFormatters.rupiah(price);
}
