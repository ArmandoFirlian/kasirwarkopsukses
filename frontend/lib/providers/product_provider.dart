import 'package:flutter/foundation.dart';

import '../data/models/product_model.dart';
import '../data/services/api_service.dart';
import '../data/services/product_category_store.dart';

/// Filter katalog manajemen stok admin.
enum StockFilter { all, lowStock, inactive }

/// Mengelola daftar produk serta operasi CRUD dan fallback mode demo offline.
class ProductProvider extends ChangeNotifier {
  ProductProvider({
    ApiService? apiService,
    ProductCategoryStore? categoryStore,
  }) : _apiService = apiService ?? ApiService(),
       _categoryStore = categoryStore ?? ProductCategoryStore.instance;

  static const List<ProductModel> _demoProducts = [
    ProductModel(id: 1, name: 'Kopi Susu Aren', price: 18000, stock: 24),
    ProductModel(id: 2, name: 'Indomie Special Telur', price: 16000, stock: 18),
    ProductModel(
      id: 3,
      name: 'Roti Bakar Coklat Keju',
      categoryName: 'Makanan',
      price: 20000,
      stock: 12,
    ),
    ProductModel(id: 4, name: 'Es Teh Manis Jumbo', price: 8000, stock: 50),
    ProductModel(id: 5, name: 'Pisang Goreng Crispy', price: 15000, stock: 15),
    ProductModel(id: 6, name: 'Kopi Tubruk Gayo', price: 14000, stock: 30),
    ProductModel(id: 7, name: 'Cireng Bumbu Rujak', price: 12000, stock: 5),
    ProductModel(id: 8, name: 'Matcha Latte Ice', price: 22000, stock: 19),
  ];

  final ApiService _apiService;
  final ProductCategoryStore _categoryStore;
  Map<MenuCategory, int> _backendCategoryIds = const {};
  bool _categoriesChecked = false;
  List<ProductModel> _products = [];
  List<ProductModel> _lowStockProducts = [];
  bool _isLoading = false;
  bool _isDemoMode = false;
  String? _errorMessage;

  List<ProductModel> get products => List.unmodifiable(_products);
  List<ProductModel> get activeProducts =>
      List.unmodifiable(_products.where((p) => p.isActive));
  List<ProductModel> get lowStockProducts =>
      List.unmodifiable(_lowStockProducts);
  bool get isLoading => _isLoading;
  bool get isDemoMode => _isDemoMode;
  String? get errorMessage => _errorMessage;

  Future<void> loadProducts({bool includeInactive = false}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _categoryStore.ensureLoaded();
      if (!_categoriesChecked) {
        _backendCategoryIds = await _apiService.fetchCategoryIds();
        _categoriesChecked = true;
      }
      final fetched = await _apiService.fetchProducts(
        includeInactive: includeInactive,
      );
      _products = fetched.map(_categoryStore.applyIfMissing).toList();
      _lowStockProducts = _products
          .where((p) => p.isActive && p.stock <= 5)
          .toList();
      _isDemoMode = false;
    } on UnauthorizedException catch (e) {
      _isDemoMode = false;
      _errorMessage = e.message;
    } catch (e) {
      // Fallback ke data demo agar tampilan POS tetap bisa di-preview tanpa server
      _products = List.of(_demoProducts);
      _lowStockProducts = _demoProducts.where((p) => p.stock <= 5).toList();
      _isDemoMode = true;
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadLowStockProducts() async {
    if (_isDemoMode) {
      _lowStockProducts = _products
          .where((p) => p.isActive && p.stock <= 5)
          .toList();
      notifyListeners();
      return;
    }

    try {
      await _categoryStore.ensureLoaded();
      final fetched = await _apiService.fetchLowStockProducts();
      _lowStockProducts = fetched.map(_categoryStore.applyIfMissing).toList();
      notifyListeners();
    } on UnauthorizedException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    } catch (_) {
      _lowStockProducts = _products
          .where((p) => p.isActive && p.stock <= 5)
          .toList();
      notifyListeners();
    }
  }

  int? _resolveBackendCategoryId(ProductModel product) {
    final desired = product.resolvedCategory;
    return _backendCategoryIds[desired];
  }

  Future<void> addProduct(ProductModel product) async {
    final chosenLabel = product.categoryName ?? product.resolvedCategory.label;
    if (_isDemoMode) {
      final nextId =
          (_products.isEmpty
              ? 0
              : _products.map((p) => p.id).reduce((a, b) => a > b ? a : b)) +
          1;
      final savedDemo = product.copyWith(id: nextId, categoryName: chosenLabel);
      await _categoryStore.saveCategory(
        productId: nextId,
        productName: savedDemo.name,
        categoryLabel: chosenLabel,
      );
      _products = [..._products, savedDemo];
      notifyListeners();
      return;
    }

    if (!_categoriesChecked) {
      _backendCategoryIds = await _apiService.fetchCategoryIds();
      _categoriesChecked = true;
    }
    final backendCatId = _resolveBackendCategoryId(product);
    final requestPayload = ProductModel(
      id: product.id,
      categoryId: backendCatId,
      categoryName: chosenLabel,
      name: product.name,
      price: product.price,
      stock: product.stock,
      isActive: product.isActive,
      imageUrl: product.imageUrl,
    );

    final created = await _apiService.createProduct(requestPayload);
    await _categoryStore.saveCategory(
      productId: created.id,
      productName: created.name,
      categoryLabel: chosenLabel,
    );
    final enriched = _categoryStore.applyIfMissing(created);
    _products = [..._products, enriched];
    notifyListeners();
  }

  Future<void> editProduct(int id, ProductModel product) async {
    final chosenLabel = product.categoryName ?? product.resolvedCategory.label;
    if (_isDemoMode) {
      final savedDemo = product.copyWith(id: id, categoryName: chosenLabel);
      await _categoryStore.saveCategory(
        productId: id,
        productName: savedDemo.name,
        categoryLabel: chosenLabel,
      );
      _products = _products.map((p) => p.id == id ? savedDemo : p).toList();
      notifyListeners();
      return;
    }

    if (!_categoriesChecked) {
      _backendCategoryIds = await _apiService.fetchCategoryIds();
      _categoriesChecked = true;
    }
    final backendCatId = _resolveBackendCategoryId(product);
    final requestPayload = ProductModel(
      id: id,
      categoryId: backendCatId,
      categoryName: chosenLabel,
      name: product.name,
      price: product.price,
      stock: product.stock,
      isActive: product.isActive,
      imageUrl: product.imageUrl,
    );

    final updated = await _apiService.updateProduct(id, requestPayload);
    await _categoryStore.saveCategory(
      productId: updated.id,
      productName: updated.name,
      categoryLabel: chosenLabel,
    );
    final enriched =
        updated.categoryName != null && updated.categoryName!.trim().isNotEmpty
        ? updated
        : updated.copyWith(categoryName: chosenLabel);
    _products = _products.map((p) => p.id == id ? enriched : p).toList();
    notifyListeners();
  }

  Future<void> removeProduct(int id) async {
    if (_isDemoMode) {
      _products = _products.where((p) => p.id != id).toList();
      notifyListeners();
      return;
    }
    await _apiService.deleteProduct(id);
    // Backend menonaktifkan menu (is_active = false) agar riwayat transaksi utuh
    _products = _products
        .map((p) => p.id == id ? p.copyWith(isActive: false) : p)
        .toList();
    _lowStockProducts = _lowStockProducts.where((p) => p.id != id).toList();
    notifyListeners();
  }
}
