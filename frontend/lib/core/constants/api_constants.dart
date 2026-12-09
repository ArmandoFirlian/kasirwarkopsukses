import 'package:flutter/foundation.dart';

/// Konfigurasi endpoint API backend Laravel.
///
/// Mendukung override saat build produksi melalui `--dart-define=API_URL=https://domain-api.com/api/v1`.
class ApiConstants {
  ApiConstants._();

  static const String _envApiUrl = String.fromEnvironment('API_URL');

  /// Mengembalikan base URL API berdasarkan [overrideUrl] (jika diisi) atau platform lokal:
  /// - Web / Desktop: http://127.0.0.1:8000/api/v1
  /// - Android Emulator: http://10.0.2.2:8000/api/v1
  static String resolveBaseUrl({
    String? overrideUrl,
    required bool isWeb,
    required TargetPlatform platform,
  }) {
    final trimmed = (overrideUrl ?? '').trim();
    if (trimmed.isNotEmpty) {
      return trimmed.replaceAll(RegExp(r'/+$'), '');
    }
    if (!isWeb && platform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  static String get baseUrl => resolveBaseUrl(
    overrideUrl: _envApiUrl,
    isWeb: kIsWeb,
    platform: defaultTargetPlatform,
  );

  // Auth
  static String get login => '$baseUrl/auth/login';
  static String get logout => '$baseUrl/auth/logout';
  static String get me => '$baseUrl/auth/me';

  // Public (Pembeli / Customer tanpa login)
  static String get publicMenu => '$baseUrl/public/menu';
  static String get publicOrders => '$baseUrl/public/orders';

  // Catalog
  static String get products => '$baseUrl/products';
  static String get productsLowStock => '$baseUrl/products/low-stock';
  static String get categories => '$baseUrl/categories';

  // Transactions & Web Orders
  static String get transactions => '$baseUrl/transactions';
  static String get orders => '$baseUrl/orders';

  // Reports
  static String get reports => '$baseUrl/reports/daily';
  static String get reportsMonthly => '$baseUrl/reports/monthly';
}
