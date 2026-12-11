import '../../domain/models/item.dart';

/// Repository Single Source of Truth untuk katalog menu/paket bahan masak.
class ItemRepository {
  ItemRepository({List<Item>? initialItems})
    : _items = List<Item>.unmodifiable(initialItems ?? _defaultItems);

  static const List<Item> _defaultItems = [
    Item(
      id: '1',
      title: 'Ayam Geprek Sambal Korek',
      subtitle: 'Ayam, sambal korek, nasi',
      description: 'Paket ayam geprek dengan sambal korek.',
      merchantName: 'Dapur Bu Tini',
      category: 'Paket Masak',
      imageUrl:
          'https://images.unsplash.com/photo-1547592180-85f173990554?auto=format&fit=crop&w=900&q=85',
      price: 18000,
      rating: 4.9,
      ingredients: ['Ayam', 'Cabai rawit', 'Bawang putih', 'Nasi'],
      cookingDuration: '25 menit',
      recipeSteps: [
        'Goreng ayam hingga matang dan berwarna keemasan.',
        'Ulek cabai rawit dan bawang putih, lalu siram sedikit minyak panas.',
        'Geprek ayam di atas sambal dan sajikan bersama nasi.',
      ],
    ),
    Item(
      id: '2',
      title: 'Cah Kangkung Terasi',
      subtitle: 'Kangkung segar, bumbu terasi',
      description: 'Sayur segar siap dimasak.',
      merchantName: 'Pasar Segar Bu Sari',
      category: 'Segar',
      imageUrl:
          'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=900&q=85',
      price: 8500,
      rating: 4.7,
      ingredients: ['Kangkung', 'Bumbu terasi', 'Bawang merah', 'Cabai'],
      cookingDuration: '18 menit',
      recipeSteps: [
        'Tumis bawang merah, cabai, dan bumbu terasi hingga harum.',
        'Masukkan kangkung dan aduk hingga layu.',
        'Tambahkan sedikit air, masak hingga matang, lalu sajikan.',
      ],
    ),
    Item(
      id: '3',
      title: 'Sup Telur Bakso Gurih',
      subtitle: 'Telur, bakso, sayuran',
      description: 'Lauk praktis untuk makan sehari-hari.',
      merchantName: 'Kantin Mbak Sari',
      category: 'Lauk Instan',
      imageUrl:
          'https://images.unsplash.com/photo-1547592166-23ac45744acd?auto=format&fit=crop&w=900&q=85',
      price: 12000,
      rating: 4.8,
      ingredients: ['Telur', 'Bakso sapi', 'Wortel', 'Daun bawang'],
      cookingDuration: '30 menit',
      recipeSteps: [
        'Didihkan air dan masukkan wortel hingga mulai lunak.',
        'Tambahkan bakso dan bumbu, lalu masak hingga mendidih.',
        'Masukkan telur dan daun bawang, aduk perlahan hingga matang.',
      ],
    ),
    Item(
      id: '4',
      title: 'Tumis Tempe Orek',
      subtitle: 'Tempe, kecap, bumbu pilihan',
      description: 'Menu hemat dengan bahan yang sudah ditakar.',
      merchantName: 'Dapur Hemat Kampus',
      category: 'Hemat Kos',
      imageUrl:
          'https://images.unsplash.com/photo-1547592180-85f173990554?auto=format&fit=crop&w=900&q=85',
      price: 9500,
      rating: 4.6,
      ingredients: ['Tempe', 'Kecap manis', 'Bawang merah', 'Cabai'],
      cookingDuration: '20 menit',
      recipeSteps: [
        'Potong tempe kecil-kecil, lalu goreng hingga setengah kering.',
        'Tumis bawang merah dan cabai hingga harum.',
        'Masukkan tempe dan kecap, aduk hingga bumbu meresap.',
      ],
    ),
  ];

  final List<Item> _items;

  /// Mengambil seluruh daftar menu secara sinkron dari cache repository.
  List<Item> getCachedItems() => _items;

  /// Mengambil daftar menu secara asinkron.
  Future<List<Item>> fetchItems() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    return _items;
  }

  /// Mengambil daftar menu milik satu UMKM berdasarkan nama toko.
  Future<List<Item>> fetchItemsByMerchant(String merchantName) async {
    final all = await fetchItems();
    final target = merchantName.toLowerCase();
    return all
        .where((item) => item.merchantName.toLowerCase() == target)
        .toList();
  }
}
