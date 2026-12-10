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
    this.categoryName,
    this.isActive = true,
    this.imageUrl,
    this.imageAsset,
    this.available = true,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] as num).toInt(),
      categoryId: (json['category_id'] as num?)?.toInt(),
      categoryName: _parseCategoryName(json),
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
      categoryId: (json['category_id'] as num?)?.toInt(),
      categoryName: _parseCategoryName(json),
      name: json['name'] as String,
      price: (json['price'] as num).toInt(),
      stock: isAvailable ? 99 : 0,
      imageUrl: json['image_url'] as String?,
      available: isAvailable,
    );
  }

  /// Membaca `json['category']?['name'] ?? json['category']` secara aman
  /// baik saat `category` berupa objek Map maupun String.
  static String? _parseCategoryName(Map<String, dynamic> json) {
    final raw = json['category'];
    if (raw is Map) {
      final nested = raw['name'] ?? raw['slug'];
      if (nested is String && nested.trim().isNotEmpty) {
        return nested.trim();
      }
    } else if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    final alt = json['category_name'];
    if (alt is String && alt.trim().isNotEmpty) {
      return alt.trim();
    }
    return null;
  }

  /// Pemetaan langsung nama menu persis ke foto produk studio berlatar putih polos.
  static const Map<String, String> _exactAssetMap = {
    'signature keycu': 'assets/images/menu/signature_keycu.jpg',
    'amelcie': 'assets/images/menu/amelcie.jpg',
    'red kiss': 'assets/images/menu/red_kiss.jpg',
    'cinna-pine': 'assets/images/menu/cinna_pine.jpg',
    'americano': 'assets/images/menu/americano.jpg',
    'amestro': 'assets/images/menu/amestro.jpg',
    'coffee latte': 'assets/images/menu/coffee_latte.jpg',
    'coffe latte': 'assets/images/menu/coffee_latte.jpg',
    'moccacino': 'assets/images/menu/moccacino.jpg',
    'gula aren': 'assets/images/menu/gula_aren.jpg',
    'salted caramel': 'assets/images/menu/salted_caramel.jpg',
    'roma': 'assets/images/menu/roma.jpg',
    'butterscotch': 'assets/images/menu/butterscotch.jpg',
    'vanilla': 'assets/images/menu/vanilla.jpg',
    'hazelnut': 'assets/images/menu/hazelnut.jpg',
    'banana': 'assets/images/menu/banana.jpg',
    'ice banana milk': 'assets/images/menu/banana.jpg',
    'mount blanc': 'assets/images/menu/mount_blanc.jpg',
    'coklat clasic': 'assets/images/menu/coklat_clasic.jpg',
    'coklat susu': 'assets/images/menu/coklat_susu.jpg',
    'coklat matcha': 'assets/images/menu/coklat_matcha.jpg',
    'matcha': 'assets/images/menu/matcha.jpg',
    'matcha cloud': 'assets/images/menu/matcha_cloud.jpg',
    'red velvet': 'assets/images/menu/red_velvet.jpg',
    'teh': 'assets/images/menu/teh.jpg',
    'es teh': 'assets/images/menu/teh.jpg',
    'es susu tape': 'assets/images/menu/es_susu_tape.jpg',
    'ciggaretess signature': 'assets/images/menu/ciggaretess_signature.jpg',
    'wedang tape': 'assets/images/menu/wedang_tape.jpg',
    'wedang tape panas': 'assets/images/menu/wedang_tape_panas.jpg',
    'wedang jahe roti': 'assets/images/menu/wedang_jahe_roti.jpg',
    'wedang jahe roti panas': 'assets/images/menu/wedang_jahe_roti_panas.jpg',
    'wedang jahe': 'assets/images/menu/wedang_jahe.jpg',
    'wedang jahe abang': 'assets/images/menu/wedang_jahe_abang.jpg',
    'wedang jahe susu': 'assets/images/menu/wedang_jahe_susu.jpg',
    'wedang badeg': 'assets/images/menu/wedang_badeg.jpg',
    'nasi telur sukses': 'assets/images/menu/nasi_telur_sukses.jpg',
    'mie gongso': 'assets/images/menu/mie_gongso.jpg',
    'mie kuah gongso': 'assets/images/menu/mie_kuah_gongso.jpg',
    'nasi goreng keycu': 'assets/images/menu/nasi_goreng_keycu.jpg',
    'nasi sambal matah': 'assets/images/menu/nasi_sambal_matah.jpg',
    'omelet mie': 'assets/images/menu/omelet_mie.jpg',
    'extra telur': 'assets/images/menu/extra_telur.jpg',
    'pangsit ayam': 'assets/images/menu/pangsit_ayam.jpg',
    'roti goreng': 'assets/images/menu/roti_goreng.jpg',
    'pisang bakar warsus': 'assets/images/menu/pisang_bakar_warsus.jpg',
    'french fries': 'assets/images/menu/french_fries.jpg',
    'cheesecake': 'assets/images/menu/cheesecake.jpg',
    'dimsum': 'assets/images/menu/dimsum.jpg',
  };

  /// Urutan prioritas pencocokan kata kunci ke gambar lokal di `assets/images/`.
  static const List<(List<String>, String)> _assetKeywordMap = [
    (['kopi susu', 'aren'], 'assets/images/kopi_susu_aren.jpg'),
    (['indomie', 'mie', 'omelet'], 'assets/images/indomie_telur.jpg'),
    (['roti'], 'assets/images/roti_bakar.jpg'),
    (['teh'], 'assets/images/es_teh_jumbo.jpg'),
    (['pisang'], 'assets/images/pisang_goreng.jpg'),
    (
      ['tubruk', 'kopi', 'coffee', 'americano', 'moccacino', 'latte'],
      'assets/images/kopi_tubruk.jpg',
    ),
    (['cireng'], 'assets/images/cireng_rujak.jpg'),
    (['matcha'], 'assets/images/matcha_latte.jpg'),
  ];

  /// Kata kunci minuman dicek lebih dulu sebelum makanan (fallback saat `category` API kosong).
  static const List<String> _drinkPriorityKeywords = [
    'wedang',
    'kopi',
    'coffee',
    'teh',
    'coklat',
    'matcha',
    'latte',
    'americano',
    'moccacino',
    'red velvet',
    'vanilla',
    'butterscotch',
    'salted caramel',
    'hazelnut',
    'gula aren',
    'banana',
    'amelcie',
    'amestro',
    'cinna-pine',
    'red kiss',
    'roma',
    'signature keycu',
    'mount blanc',
    'ciggaretess',
  ];

  static const List<String> _foodKeywords = [
    'nasi',
    'mie',
    'indomie',
    'omelet',
    'telur',
    'roti goreng',
    'roti bakar',
    'pisang',
    'dimsum',
    'pangsit',
    'french fries',
    'kentang',
    'cheesecake',
    'cireng',
  ];

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String name;
  final int price;
  final int stock;
  final bool isActive;
  final String? imageUrl;
  final String? imageAsset;
  final bool available;

  /// Mengelompokkan produk menjadi Makanan atau Minuman dengan prioritas:
  /// 1. Field `category` dari JSON API (`json['category']?['name'] ?? json['category']`)
  /// 2. `categoryId` (jika dikirim tanpa objek `category`)
  /// 3. Fallback deteksi kata kunci nama menu (minuman lebih dulu sebelum makanan)
  MenuCategory get resolvedCategory {
    final rawCategory = categoryName?.trim().toLowerCase();
    if (rawCategory != null && rawCategory.isNotEmpty) {
      if (rawCategory.contains('minum') ||
          rawCategory.contains('drink') ||
          rawCategory.contains('beverage') ||
          rawCategory.contains('coffee') ||
          rawCategory.contains('kopi')) {
        return MenuCategory.drink;
      }
      if (rawCategory.contains('makan') ||
          rawCategory.contains('food') ||
          rawCategory.contains('snack') ||
          rawCategory.contains('cemilan') ||
          rawCategory.contains('camilan')) {
        return MenuCategory.food;
      }
      if (rawCategory.contains('lain') ||
          rawCategory.contains('rokok') ||
          rawCategory.contains('other')) {
        return MenuCategory.all;
      }
    }

    if (categoryId == 1) return MenuCategory.food;
    if (categoryId == 2) return MenuCategory.drink;

    final lower = name.toLowerCase();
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
    final lower = name.trim().toLowerCase();
    final exact = _exactAssetMap[lower];
    if (exact != null) return exact;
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
    String? categoryName,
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
      categoryName: categoryName ?? this.categoryName,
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
