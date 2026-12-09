import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/product_model.dart';

/// Menyimpan pilihan kategori menu (Makanan / Minuman) yang dipilih Admin secara lokal
/// sebagai pendamping ketika field `category` dari API backend masih bernilai `null`.
class ProductCategoryStore {
  ProductCategoryStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static final ProductCategoryStore instance = ProductCategoryStore();

  static const String _storageKey = 'warkop_product_categories_v1';

  final FlutterSecureStorage _storage;
  Map<String, String> _cache = {};
  bool _loaded = false;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _cache = decoded.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          );
        }
      }
    } catch (_) {
      _cache = {};
    }
    _loaded = true;
  }

  Future<void> saveCategory({
    required int productId,
    required String productName,
    required String categoryLabel,
  }) async {
    await ensureLoaded();
    if (productId > 0) {
      _cache['id:$productId'] = categoryLabel;
    }
    final normalizedName = productName.trim().toLowerCase();
    if (normalizedName.isNotEmpty) {
      _cache['name:$normalizedName'] = categoryLabel;
    }
    try {
      await _storage.write(key: _storageKey, value: jsonEncode(_cache));
    } catch (_) {
      // Abaikan kegagalan tulis storage pada lingkungan pengujian tertentu.
    }
  }

  /// Melengkapi [product] dengan `categoryName` tersimpan hanya jika
  /// `categoryName` asli dari backend masih kosong (`null`).
  ProductModel applyIfMissing(ProductModel product) {
    if (product.categoryName != null &&
        product.categoryName!.trim().isNotEmpty) {
      return product;
    }
    final byId = _cache['id:${product.id}'];
    final byName = _cache['name:${product.name.trim().toLowerCase()}'];
    final saved = byId ?? byName;
    if (saved == null || saved.isEmpty) {
      return product;
    }
    return product.copyWith(categoryName: saved);
  }
}
