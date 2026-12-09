import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';
import '../models/cart_item_model.dart';
import '../models/daily_report_model.dart';
import '../models/product_model.dart';
import '../models/public_order_model.dart';
import '../models/transaction_model.dart';

/// Exception khusus saat token tidak valid atau kedaluwarsa (HTTP 401).
class UnauthorizedException implements Exception {
  const UnauthorizedException([
    this.message = 'Sesi berakhir, silakan masuk kembali',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Klien HTTP untuk berkomunikasi dengan REST API Laravel.
class ApiService {
  ApiService({
    http.Client? client,
    String? Function()? tokenProvider,
    VoidCallback? onUnauthorized,
  }) : _client = client ?? http.Client(),
       _tokenProvider = tokenProvider,
       _onUnauthorized = onUnauthorized;

  final http.Client _client;
  final String? Function()? _tokenProvider;
  final VoidCallback? _onUnauthorized;

  Map<String, String> get _headers {
    final token = _tokenProvider?.call();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeBody(
    http.Response response, {
    required int expectedStatus,
    required String fallbackError,
  }) {
    Map<String, dynamic> body = const {};
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        body = decoded;
      }
    }

    if (response.statusCode == expectedStatus) {
      return body;
    }

    final message = body['message'];
    final errorMsg = message is String && message.isNotEmpty
        ? message
        : fallbackError;

    if (response.statusCode == 401) {
      _onUnauthorized?.call();
      throw UnauthorizedException(errorMsg);
    }

    throw Exception(errorMsg);
  }

  /// Mengambil peta kategori (`Makanan` / `Minuman` -> `id`) dari `/api/v1/categories`
  /// apabila endpoint kategori sudah tersedia di backend.
  Future<Map<MenuCategory, int>> fetchCategoryIds() async {
    try {
      final response = await _client.get(
        Uri.parse(ApiConstants.categories),
        headers: _headers,
      );
      if (response.statusCode != 200 || response.body.isEmpty) {
        return const {};
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const {};
      final rawList = decoded['data'];
      if (rawList is! List) return const {};

      final result = <MenuCategory, int>{};
      for (final item in rawList) {
        if (item is! Map) continue;
        final id = (item['id'] as num?)?.toInt();
        final label = (item['name'] ?? item['slug'] ?? '')
            .toString()
            .toLowerCase();
        if (id == null) continue;
        if (label.contains('makan') || label.contains('food')) {
          result.putIfAbsent(MenuCategory.food, () => id);
        } else if (label.contains('minum') || label.contains('drink')) {
          result.putIfAbsent(MenuCategory.drink, () => id);
        }
      }
      return result;
    } catch (_) {
      return const {};
    }
  }

  /// Mengambil daftar produk dari `/api/v1/products`.
  Future<List<ProductModel>> fetchProducts({
    bool includeInactive = false,
  }) async {
    final baseUri = Uri.parse(ApiConstants.products);
    final uri = includeInactive
        ? baseUri.replace(queryParameters: {'include_inactive': '1'})
        : baseUri;
    final response = await _client.get(uri, headers: _headers);
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil data produk',
    );
    final list = body['data'] as List<dynamic>;
    return list
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Mengambil daftar produk stok menipis dari `/api/v1/products/low-stock`.
  Future<List<ProductModel>> fetchLowStockProducts() async {
    final response = await _client.get(
      Uri.parse(ApiConstants.productsLowStock),
      headers: _headers,
    );
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil data stok menipis',
    );
    final list = body['data'] as List<dynamic>;
    return list
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Menambahkan produk baru ke `/api/v1/products`.
  Future<ProductModel> createProduct(ProductModel product) async {
    final response = await _client.post(
      Uri.parse(ApiConstants.products),
      headers: _headers,
      body: jsonEncode(product.toJson()),
    );
    final body = _decodeBody(
      response,
      expectedStatus: 201,
      fallbackError: 'Gagal menambahkan produk',
    );
    return ProductModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Memperbarui data produk berdasarkan [id].
  Future<ProductModel> updateProduct(int id, ProductModel product) async {
    final response = await _client.put(
      Uri.parse('${ApiConstants.products}/$id'),
      headers: _headers,
      body: jsonEncode(product.toJson()),
    );
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal memperbarui produk',
    );
    return ProductModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Menonaktifkan produk (`is_active = false`) berdasarkan [id].
  Future<void> deleteProduct(int id) async {
    final response = await _client.delete(
      Uri.parse('${ApiConstants.products}/$id'),
      headers: _headers,
    );
    _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal menonaktifkan produk',
    );
  }

  /// Mengambil daftar transaksi harian dari `/api/v1/transactions`.
  Future<List<TransactionModel>> fetchTransactions({String? date}) async {
    final baseUri = Uri.parse(ApiConstants.transactions);
    final uri = date != null
        ? baseUri.replace(queryParameters: {'date': date})
        : baseUri;
    final response = await _client.get(uri, headers: _headers);
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil riwayat transaksi',
    );
    final list = body['data'] as List<dynamic>;
    return list
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Membuat transaksi baru ke `/api/v1/transactions`.
  Future<TransactionModel> createTransaction({
    required List<CartItemModel> items,
    required int payAmount,
    required PaymentMethod paymentMethod,
  }) async {
    final response = await _client.post(
      Uri.parse(ApiConstants.transactions),
      headers: _headers,
      body: jsonEncode({
        'items': items.map((e) => e.toTransactionItemJson()).toList(),
        'pay_amount': payAmount,
        'payment_method': paymentMethod.apiValue,
      }),
    );
    final body = _decodeBody(
      response,
      expectedStatus: 201,
      fallbackError: 'Transaksi gagal diproses',
    );
    return TransactionModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Mengambil daftar pesanan web masuk dari `/api/v1/orders`.
  Future<List<TransactionModel>> fetchOrders({String? status}) async {
    final baseUri = Uri.parse(ApiConstants.orders);
    final uri = status != null
        ? baseUri.replace(queryParameters: {'status': status})
        : baseUri;
    final response = await _client.get(uri, headers: _headers);
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil daftar pesanan web',
    );
    final list = body['data'] as List<dynamic>;
    return list
        .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Memperbarui status pesanan web (`accepted`, `completed`, `cancelled`).
  Future<TransactionModel> updateOrderStatus(
    int id, {
    required String status,
    int? payAmount,
  }) async {
    final response = await _client.patch(
      Uri.parse('${ApiConstants.orders}/$id/status'),
      headers: _headers,
      body: jsonEncode({'status': status, 'pay_amount': ?payAmount}),
    );
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal memperbarui status pesanan',
    );
    return TransactionModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Mengambil ringkasan laporan harian dari `/api/v1/reports/daily`.
  Future<DailyReportModel> fetchDailyReport({String? date}) async {
    final baseUri = Uri.parse(ApiConstants.reports);
    final uri = date != null
        ? baseUri.replace(queryParameters: {'date': date})
        : baseUri;
    final response = await _client.get(uri, headers: _headers);
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil laporan harian',
    );
    return DailyReportModel.fromJson(body);
  }

  /// Mengambil ringkasan laporan bulanan & top 5 menu dari `/api/v1/reports/monthly`.
  Future<MonthlyReportModel> fetchMonthlyReport({String? month}) async {
    final baseUri = Uri.parse(ApiConstants.reportsMonthly);
    final uri = month != null
        ? baseUri.replace(queryParameters: {'month': month})
        : baseUri;
    final response = await _client.get(uri, headers: _headers);
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil laporan bulanan',
    );
    final data = body['data'] as Map<String, dynamic>;
    return MonthlyReportModel.fromJson(data);
  }

  /// Mengambil daftar menu publik (tanpa login) dari `/api/v1/public/menu`.
  Future<List<ProductModel>> fetchPublicMenu() async {
    final response = await _client.get(
      Uri.parse(ApiConstants.publicMenu),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Gagal mengambil menu pelanggan',
    );
    final list = body['data'] as List<dynamic>;
    return list
        .map((e) => ProductModel.fromPublicJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Mengirim pesanan pelanggan ke `/api/v1/public/orders` dan mengembalikan kode pesanan.
  Future<PublicOrderModel> createPublicOrder({
    required String customerName,
    required List<CartItemModel> items,
    required PaymentMethod paymentMethod,
  }) async {
    final response = await _client.post(
      Uri.parse(ApiConstants.publicOrders),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'customer_name': customerName,
        'items': items.map((e) => e.toTransactionItemJson()).toList(),
        'payment_method': paymentMethod.apiValue,
      }),
    );
    final body = _decodeBody(
      response,
      expectedStatus: 201,
      fallbackError: 'Gagal mengirim pesanan',
    );
    return PublicOrderModel.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Mengecek status pesanan pelanggan berdasarkan [orderCode].
  Future<PublicOrderModel> fetchPublicOrderStatus(String orderCode) async {
    final response = await _client.get(
      Uri.parse('${ApiConstants.publicOrders}/${orderCode.trim().toUpperCase()}'),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );
    final body = _decodeBody(
      response,
      expectedStatus: 200,
      fallbackError: 'Kode pesanan tidak ditemukan',
    );
    return PublicOrderModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}
