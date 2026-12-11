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

  factory Item.fromJson(Map<String, dynamic> json) {
    List<String> readStringList(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw.whereType<String>().toList(growable: false);
    }

    return Item(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      merchantName: json['merchantName']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString(),
      price: (json['price'] as num?)?.toInt(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      ingredients: readStringList('ingredients'),
      cookingDuration: json['cookingDuration']?.toString(),
      recipeSteps: readStringList('recipeSteps'),
    );
  }

  String get priceLabel => AppFormatters.rupiah(price);
}
