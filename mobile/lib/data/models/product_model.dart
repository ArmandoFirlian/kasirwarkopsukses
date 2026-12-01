/// Kategori menu untuk pemisahan di tampilan Kasir dan Pembeli.
enum MenuCategory {
  all('Semua'),
  food('Makanan'),
  drink('Minuman');

  const MenuCategory(this.label);

  final String label;
}

/// Model data produk menu warkop.
class ProductModel {
  const ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.categoryId,
    this.isActive = true,
    this.imageUrl,
    this.imageAsset,
    this.available = true,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] as num).toInt(),
      categoryId: (json['category_id'] as num?)?.toInt(),
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      stock: (json['stock'] as num).toInt(),
      isActive: json['is_active'] as bool? ?? true,
      imageUrl: json['image_url'] as String?,
    );
  }

  /// Parsing endpoint publik `/api/v1/public/menu` yang mengembalikan `available`.
  factory ProductModel.fromPublicJson(Map<String, dynamic> json) {
    final isAvailable = json['available'] as bool? ?? true;
    return ProductModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      stock: isAvailable ? 99 : 0,
      available: isAvailable,
    );
  }

  /// Urutan prioritas pencocokan kata kunci ke gambar lokal di `assets/images/`.
  static const List<(List<String>, String)> _assetKeywordMap = [
    (['kopi susu', 'aren'], 'assets/images/kopi_susu_aren.jpg'),
    (['indomie', 'mie', 'omelet'], 'assets/images/indomie_telur.jpg'),
    (['roti'], 'assets/images/roti_bakar.jpg'),
    (['teh'], 'assets/images/es_teh_jumbo.jpg'),
    (['pisang'], 'assets/images/pisang_goreng.jpg'),
    (['tubruk', 'kopi', 'coffee', 'americano', 'moccacino', 'latte'], 'assets/images/kopi_tubruk.jpg'),
    (['cireng'], 'assets/images/cireng_rujak.jpg'),
    (['matcha'], 'assets/images/matcha_latte.jpg'),
  ];

  static const List<String> _drinkPriorityKeywords = [
    'wedang',
    'kopi',
    'coffee',
    'teh',
    'matcha',
    'latte',
    'americano',
    'moccacino',
    'coklat',
    'red velvet',
    'caramel',
    'butterscotch',
    'vanilla',
    'hazelnut',
    'gula aren',
    'signature',
    'red kiss',
    'cinna-pine',
    'amelcie',
    'amestro',
    'roma',
    'mount blanc',
    'banana',
  ];

  static const List<String> _foodKeywords = [
    'nasi',
    'mie',
    'indomie',
    'omelet',
    'telur',
    'pangsit',
    'roti',
    'pisang',
    'fries',
    'kentang',
    'cheesecake',
    'dimsum',
    'cireng',
    'ayam',
    'sosis',
    'bakso',
    'snack',
  ];

  final int id;
  final int? categoryId;
  final String name;
  final int price;
  final int stock;
  final bool isActive;
  final String? imageUrl;
  final String? imageAsset;
  final bool available;

  /// Mengelompokkan produk menjadi Makanan atau Minuman berdasarkan `categoryId`
  /// (jika tersedia) atau nama menu warkop.
  MenuCategory get resolvedCategory {
    if (categoryId == 1) return MenuCategory.food;
    if (categoryId == 2) return MenuCategory.drink;

    final lower = name.toLowerCase();
    // Produk non-konsumsi (mis. rokok) hanya tampil di "Semua"
    if (lower.contains('ciggaret') || lower.contains('rokok')) {
      return MenuCategory.all;
    }
    // Cek minuman prioritas terlebih dulu (mis. "Wedang Jahe Roti")
    if (_drinkPriorityKeywords.any(lower.contains)) {
      return MenuCategory.drink;
    }
    if (_foodKeywords.any(lower.contains)) {
      return MenuCategory.food;
    }
    return MenuCategory.drink;
  }

  /// Mengembalikan path aset gambar yang cocok berdasarkan nama produk
  /// agar tetap tampil bergambar di mode demo maupun dari API Laravel.
  String? get resolvedAssetImage {
    if (imageAsset != null) return imageAsset;
    final lower = name.toLowerCase();
    for (final (keywords, assetPath) in _assetKeywordMap) {
      if (keywords.any(lower.contains)) {
        return assetPath;
      }
    }
    return null;
  }

  ProductModel copyWith({
    int? id,
    int? categoryId,
    String? name,
    int? price,
    int? stock,
    bool? isActive,
    String? imageUrl,
    String? imageAsset,
    bool? available,
  }) {
    return ProductModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      imageUrl: imageUrl ?? this.imageUrl,
      imageAsset: imageAsset ?? this.imageAsset,
      available: available ?? this.available,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (categoryId != null) 'category_id': categoryId,
      'name': name,
      'price': price,
      'stock': stock,
      'is_active': isActive,
      if (imageUrl != null) 'image_url': imageUrl,
    };
  }
}
