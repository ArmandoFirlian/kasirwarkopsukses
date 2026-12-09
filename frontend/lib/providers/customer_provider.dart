import 'package:flutter/foundation.dart';

import '../data/models/cart_item_model.dart';
import '../data/models/product_model.dart';
import '../data/models/public_order_model.dart';
import '../data/models/transaction_model.dart';
import '../data/services/api_service.dart';
import '../data/services/product_category_store.dart';

/// Mengelola katalog publik, keranjang, dan pelacakan nomor pesanan pelanggan.
class CustomerProvider extends ChangeNotifier {
  CustomerProvider({
    ApiService? apiService,
    ProductCategoryStore? categoryStore,
  }) : _apiService = apiService ?? ApiService(),
       _categoryStore = categoryStore ?? ProductCategoryStore.instance;

  static const List<ProductModel> _demoMenu = [
    ProductModel(id: 1, name: 'Kopi Susu Aren', price: 18000, stock: 99),
    ProductModel(id: 2, name: 'Indomie Special Telur', price: 16000, stock: 99),
    ProductModel(
      id: 3,
      name: 'Roti Bakar Coklat Keju',
      categoryName: 'Makanan',
      price: 20000,
      stock: 99,
    ),
    ProductModel(id: 4, name: 'Es Teh Manis Jumbo', price: 8000, stock: 99),
    ProductModel(id: 5, name: 'Pisang Goreng Crispy', price: 15000, stock: 99),
    ProductModel(id: 6, name: 'Kopi Tubruk Gayo', price: 14000, stock: 99),
    ProductModel(id: 7, name: 'Cireng Bumbu Rujak', price: 12000, stock: 99),
    ProductModel(id: 8, name: 'Matcha Latte Ice', price: 22000, stock: 99),
  ];

  final ApiService _apiService;
  final ProductCategoryStore _categoryStore;

  List<ProductModel> _menu = [];
  final List<CartItemModel> _cart = [];
  final List<PublicOrderModel> _orders = [];

  String _searchQuery = '';
  MenuCategory _selectedCategory = MenuCategory.all;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _isDemoMode = false;
  String? _errorMessage;

  List<ProductModel> get menu => List.unmodifiable(_menu);
  List<CartItemModel> get cart => List.unmodifiable(_cart);
  List<PublicOrderModel> get orders => List.unmodifiable(_orders);
  String get searchQuery => _searchQuery;
  MenuCategory get selectedCategory => _selectedCategory;
  PaymentMethod get paymentMethod => _paymentMethod;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get isDemoMode => _isDemoMode;
  String? get errorMessage => _errorMessage;

  int get totalItems => _cart.fold(0, (sum, item) => sum + item.quantity);
  int get subtotal => _cart.fold(0, (sum, item) => sum + item.subtotal);

  List<ProductModel> get filteredMenu {
    final query = _searchQuery.toLowerCase();
    return _menu.where((p) {
      if (!p.name.toLowerCase().contains(query)) return false;
      if (_selectedCategory == MenuCategory.all) return true;
      return p.resolvedCategory == _selectedCategory;
    }).toList();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(MenuCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setPaymentMethod(PaymentMethod method) {
    _paymentMethod = method;
    notifyListeners();
  }

  Future<void> loadMenu() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _categoryStore.ensureLoaded();
      final fetched = await _apiService.fetchPublicMenu();
      _menu = fetched.map(_categoryStore.applyIfMissing).toList();
      _isDemoMode = false;
    } catch (e) {
      _menu = List.of(_demoMenu);
      _isDemoMode = true;
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void addToCart(ProductModel product) {
    if (!product.available) return;
    final index = _cart.indexWhere((e) => e.product.id == product.id);
    if (index >= 0) {
      if (_cart[index].quantity < 99) {
        _cart[index].quantity++;
      }
    } else {
      _cart.add(CartItemModel(product: product));
    }
    notifyListeners();
  }

  void updateQuantity(int productId, int delta) {
    final index = _cart.indexWhere((e) => e.product.id == productId);
    if (index < 0) return;
    final nextQty = _cart[index].quantity + delta;
    if (nextQty <= 0) {
      _cart.removeAt(index);
    } else if (nextQty <= 99) {
      _cart[index].quantity = nextQty;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<PublicOrderModel> submitOrder(String customerName) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final PublicOrderModel created;
      if (_isDemoMode) {
        final code =
            'WS-DM${(DateTime.now().millisecondsSinceEpoch % 900 + 100)}';
        created = PublicOrderModel(
          orderCode: code,
          status: 'pending',
          customerName: customerName.trim(),
          paymentMethod: _paymentMethod,
          totalPrice: subtotal,
          createdAt: DateTime.now(),
          items: _cart
              .map(
                (e) => PublicOrderItem(
                  name: e.product.name,
                  quantity: e.quantity,
                  price: e.product.price,
                  subtotal: e.subtotal,
                ),
              )
              .toList(),
        );
      } else {
        created = await _apiService.createPublicOrder(
          customerName: customerName.trim(),
          items: _cart,
          paymentMethod: _paymentMethod,
        );
      }
      _orders.insert(0, created);
      _cart.clear();
      return created;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<PublicOrderModel> trackOrder(String code) async {
    final normalized = code.trim().toUpperCase();
    if (_isDemoMode) {
      return _orders.firstWhere(
        (o) => o.orderCode == normalized,
        orElse: () => throw Exception('Kode pesanan $normalized tidak ditemukan'),
      );
    }

    final fetched = await _apiService.fetchPublicOrderStatus(normalized);
    final idx = _orders.indexWhere((o) => o.orderCode == fetched.orderCode);
    if (idx >= 0) {
      _orders[idx] = fetched;
    } else {
      _orders.insert(0, fetched);
    }
    notifyListeners();
    return fetched;
  }

  Future<void> refreshAllOrders() async {
    if (_isDemoMode || _orders.isEmpty) return;
    for (var i = 0; i < _orders.length; i++) {
      try {
        _orders[i] = await _apiService.fetchPublicOrderStatus(
          _orders[i].orderCode,
        );
      } catch (_) {
        // Lewati jika satu pesanan gagal dimuat ulang
      }
    }
    notifyListeners();
  }
}
