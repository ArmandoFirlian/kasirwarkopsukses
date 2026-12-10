import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasir_warkop_mobile/core/constants/api_constants.dart';
import 'package:kasir_warkop_mobile/core/widgets/responsive_layout.dart';
import 'package:kasir_warkop_mobile/data/models/daily_report_model.dart';
import 'package:kasir_warkop_mobile/data/models/product_model.dart';
import 'package:kasir_warkop_mobile/data/models/transaction_model.dart';
import 'package:kasir_warkop_mobile/data/services/api_service.dart';
import 'package:kasir_warkop_mobile/data/services/auth_service.dart';
import 'package:kasir_warkop_mobile/data/services/product_category_store.dart';
import 'package:kasir_warkop_mobile/features/auth/screens/login_screen.dart';
import 'package:kasir_warkop_mobile/features/customer/screens/customer_shell_screen.dart';
import 'package:kasir_warkop_mobile/features/products/screens/product_management_screen.dart';
import 'package:kasir_warkop_mobile/features/shell/pos_shell_screen.dart';
import 'package:kasir_warkop_mobile/providers/auth_provider.dart';
import 'package:kasir_warkop_mobile/providers/customer_provider.dart';
import 'package:kasir_warkop_mobile/providers/order_provider.dart';
import 'package:kasir_warkop_mobile/providers/pos_provider.dart';
import 'package:kasir_warkop_mobile/providers/product_provider.dart';
import 'package:kasir_warkop_mobile/providers/report_provider.dart';
import 'package:provider/provider.dart';

class _StubProductProvider extends ProductProvider {
  @override
  bool get isDemoMode => true;

  @override
  Future<void> loadProducts({bool includeInactive = false}) async {}
}

class _StubReportProvider extends ReportProvider {
  @override
  Future<void> loadDailyReport({String? date}) async {}
}

class _StubOrderProvider extends OrderProvider {
  @override
  Future<void> loadOrders({String? status}) async {}
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('ProductModel.fromJson parses category_id, is_active, and image_url', () {
    final withCategory = ProductModel.fromJson({
      'id': 1,
      'category_id': 3,
      'name': 'Kopi Susu Aren',
      'price': 23000.0,
      'stock': 19,
      'is_active': true,
      'image_url': 'https://example.com/kopi.jpg',
    });

    expect(withCategory.id, 1);
    expect(withCategory.categoryId, 3);
    expect(withCategory.price, 23000);
    expect(withCategory.isActive, isTrue);
    expect(withCategory.imageUrl, 'https://example.com/kopi.jpg');

    final withoutCategory = ProductModel.fromJson({
      'id': 2,
      'category_id': null,
      'name': 'Amelcie',
      'price': 17000,
      'stock': 20,
    });

    expect(withoutCategory.categoryId, isNull);
    expect(withoutCategory.isActive, isTrue);
    expect(withoutCategory.imageUrl, isNull);
  });

  test('DailyReportModel and MonthlyReportModel parse backend payloads', () {
    final daily = DailyReportModel.fromJson({
      'date': '2026-12-02',
      'total_omset': 50000,
      'total_transactions': 2,
      'by_payment_method': [
        {'payment_method': 'cash', 'transactions': '1', 'omset': '30000'},
        {'payment_method': 'qris', 'transactions': 1, 'omset': 20000},
      ],
      'transactions': [],
    });

    expect(daily.byPaymentMethod, hasLength(2));
    expect(daily.byPaymentMethod.first.paymentMethod, PaymentMethod.cash);
    expect(daily.byPaymentMethod.first.omset, 30000);

    final monthly = MonthlyReportModel.fromJson({
      'month': '2026-12',
      'total_omset': 150000,
      'total_transactions': 6,
      'top_items': [
        {
          'product_id': 1,
          'total_qty': '5',
          'total_revenue': '90000',
          'product': {'id': 1, 'name': 'Kopi Susu Aren'},
        },
      ],
    });

    expect(monthly.month, '2026-12');
    expect(monthly.topItems, hasLength(1));
    expect(monthly.topItems.first.productName, 'Kopi Susu Aren');
    expect(monthly.topItems.first.totalQty, 5);
    expect(monthly.topItems.first.totalRevenue, 90000);
  });

  test('ApiService sends Bearer token and handles orders, low-stock, and 401', () async {
    String? capturedAuth;
    String? capturedAccept;
    var unauthorizedCalled = false;

    final client = MockClient((request) async {
      capturedAuth = request.headers['Authorization'];
      capturedAccept = request.headers['Accept'];
      if (request.url.path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'data': [
              {
                'id': 10,
                'invoice_number': 'INV-WEB-01',
                'order_code': 'WS-ABC123',
                'customer_name': 'Budi',
                'total_price': 18000,
                'pay_amount': 0,
                'change_amount': 0,
                'payment_method': 'cash',
                'source': 'web',
                'status': 'pending',
                'details': [],
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/orders/10/status')) {
        return http.Response(
          jsonEncode({
            'data': {
              'id': 10,
              'invoice_number': 'INV-WEB-01',
              'order_code': 'WS-ABC123',
              'customer_name': 'Budi',
              'total_price': 18000,
              'pay_amount': 20000,
              'change_amount': 2000,
              'payment_method': 'cash',
              'source': 'web',
              'status': 'completed',
              'details': [],
            },
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/reports/daily')) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Unauthenticated.'}),
          401,
        );
      }
      return http.Response(jsonEncode({'data': []}), 200);
    });

    final api = ApiService(
      client: client,
      tokenProvider: () => 'test-token-123',
      onUnauthorized: () => unauthorizedCalled = true,
    );

    final orders = await api.fetchOrders();
    expect(orders, hasLength(1));
    expect(orders.first.orderCode, 'WS-ABC123');
    expect(orders.first.customerName, 'Budi');
    expect(capturedAuth, 'Bearer test-token-123');
    expect(capturedAccept, 'application/json');
    expect(unauthorizedCalled, isFalse);

    final completed = await api.updateOrderStatus(
      10,
      status: 'completed',
      payAmount: 20000,
    );
    expect(completed.status, 'completed');
    expect(completed.changeAmount, 2000);

    await expectLater(
      api.fetchDailyReport(),
      throwsA(isA<UnauthorizedException>()),
    );
    expect(unauthorizedCalled, isTrue);
  });

  test('AuthProvider stores token and role on login and clears on logout', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(
          jsonEncode({
            'data': {
              'token': 'sanctum-token-abc',
              'token_type': 'Bearer',
              'user': {
                'id': 2,
                'name': 'Kasir Warkop',
                'email': 'kasir@warkop.test',
                'role': 'kasir',
              },
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'message': 'Logout berhasil'}), 200);
    });

    final authProvider = AuthProvider(
      authService: AuthService(client: mockClient),
    );

    final ok = await authProvider.login(
      email: 'kasir@warkop.test',
      password: 'password',
    );
    expect(ok, isTrue);
    expect(authProvider.isAuthenticated, isTrue);
    expect(authProvider.token, 'sanctum-token-abc');
    expect(authProvider.user?.role, 'kasir');

    final restored = AuthProvider(authService: AuthService(client: mockClient));
    await restored.loadAuthState();
    expect(restored.isAuthenticated, isTrue);
    expect(restored.token, 'sanctum-token-abc');
    expect(restored.user?.isKasir, isTrue);

    await authProvider.logout();
    expect(authProvider.isAuthenticated, isFalse);
    expect(authProvider.token, isNull);
  });

  testWidgets('PosShellScreen hides Stok and Laporan tabs for kasir role', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'data': {
            'token': 'tok-kasir',
            'token_type': 'Bearer',
            'user': {
              'id': 2,
              'name': 'Kasir Warkop',
              'email': 'kasir@warkop.test',
              'role': 'kasir',
            },
          },
        }),
        200,
      );
    });

    final authProvider = AuthProvider(
      authService: AuthService(client: mockClient),
    );
    await authProvider.login(
      email: 'kasir@warkop.test',
      password: 'password',
    );

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<ProductProvider>(
            create: (_) => _StubProductProvider(),
          ),
          ChangeNotifierProvider<PosProvider>(create: (_) => PosProvider()),
          ChangeNotifierProvider<OrderProvider>(
            create: (_) => _StubOrderProvider(),
          ),
          ChangeNotifierProvider<ReportProvider>(
            create: (_) => _StubReportProvider(),
          ),
        ],
        child: const MaterialApp(home: PosShellScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Warkop Sukses POS'), findsOneWidget);
    expect(find.text('Kasir'), findsOneWidget);
    expect(find.text('Stok'), findsNothing);
    expect(find.text('Laporan'), findsNothing);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('PosShellScreen shows Stok and Laporan tabs for admin role', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'data': {
            'token': 'tok-admin',
            'token_type': 'Bearer',
            'user': {
              'id': 1,
              'name': 'Admin Warkop',
              'email': 'admin@warkop.test',
              'role': 'admin',
            },
          },
        }),
        200,
      );
    });

    final authProvider = AuthProvider(
      authService: AuthService(client: mockClient),
    );
    await authProvider.login(
      email: 'admin@warkop.test',
      password: 'password',
    );

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<ProductProvider>(
            create: (_) => _StubProductProvider(),
          ),
          ChangeNotifierProvider<PosProvider>(create: (_) => PosProvider()),
          ChangeNotifierProvider<OrderProvider>(
            create: (_) => _StubOrderProvider(),
          ),
          ChangeNotifierProvider<ReportProvider>(
            create: (_) => _StubReportProvider(),
          ),
        ],
        child: const MaterialApp(home: PosShellScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Kasir'), findsOneWidget);
    expect(find.text('Stok'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('LoginScreen validates empty fields and submits credentials', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({'message': 'Email atau kata sandi salah'}),
        401,
      );
    });
    final authProvider = AuthProvider(
      authService: AuthService(client: mockClient),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(find.text('Username atau email tidak boleh kosong'), findsOneWidget);
    expect(find.text('Kata sandi tidak boleh kosong'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'salah@warkop.test',
    );
    await tester.enterText(find.byType(TextFormField).last, 'wrongpass');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau kata sandi salah'), findsOneWidget);
  });

  test('ProductModel prioritizes API category field before keyword fallback', () {
    // 1. Objek category {'name': ...} dari API diprioritaskan di atas nama menu
    final fromNestedObject = ProductModel.fromJson({
      'id': 101,
      'name': 'Kopi Spesial Unik',
      'price': 18000,
      'stock': 10,
      'category': {'id': 5, 'name': 'Makanan Ringan'},
    });
    expect(fromNestedObject.categoryName, 'Makanan Ringan');
    expect(fromNestedObject.resolvedCategory, MenuCategory.food);

    // 2. String category langsung pada endpoint publik
    final fromStringCategory = ProductModel.fromPublicJson({
      'id': 102,
      'name': 'Nasi Spesial Unik',
      'price': 20000,
      'available': true,
      'category': 'Minuman Dingin',
    });
    expect(fromStringCategory.categoryName, 'Minuman Dingin');
    expect(fromStringCategory.resolvedCategory, MenuCategory.drink);

    // 3. Fallback kata kunci saat category dari backend masih null/kosong:
    //    minuman dicek lebih dulu sebelum makanan
    const wedangRoti = ProductModel(
      id: 24,
      name: 'Wedang Jahe Roti',
      price: 15000,
      stock: 20,
    );
    const signatureKeycu = ProductModel(
      id: 1,
      name: 'Signature Keycu',
      price: 23000,
      stock: 19,
    );
    const mountBlanc = ProductModel(
      id: 40,
      name: 'Mount Blanc',
      price: 25000,
      stock: 20,
    );
    const ciggaretess = ProductModel(
      id: 45,
      name: 'Ciggaretess Signature',
      price: 25000,
      stock: 20,
    );
    const nasi = ProductModel(
      id: 3,
      name: 'Nasi Telur Sukses',
      price: 16000,
      stock: 20,
    );
    const rotiGoreng = ProductModel(
      id: 38,
      name: 'Roti Goreng',
      price: 15000,
      stock: 19,
    );
    const dimsum = ProductModel(id: 43, name: 'Dimsum', price: 20000, stock: 20);
    const cheesecake = ProductModel(
      id: 42,
      name: 'Cheesecake',
      price: 15000,
      stock: 20,
    );

    expect(wedangRoti.resolvedCategory, MenuCategory.drink);
    expect(signatureKeycu.resolvedCategory, MenuCategory.drink);
    expect(mountBlanc.resolvedCategory, MenuCategory.drink);
    expect(ciggaretess.resolvedCategory, MenuCategory.drink);
    expect(nasi.resolvedCategory, MenuCategory.food);
    expect(rotiGoreng.resolvedCategory, MenuCategory.food);
    expect(dimsum.resolvedCategory, MenuCategory.food);
    expect(cheesecake.resolvedCategory, MenuCategory.food);
  });

  test('ResponsiveLayout.calculateGridColumns scales columns from 2 upward', () {
    expect(ResponsiveLayout.calculateGridColumns(320), 2);
    expect(ResponsiveLayout.calculateGridColumns(390), 2);
    expect(ResponsiveLayout.calculateGridColumns(580), 3);
    expect(ResponsiveLayout.calculateGridColumns(760), 4);
    expect(ResponsiveLayout.calculateGridColumns(950), 5);
    expect(ResponsiveLayout.calculateGridColumns(1150), 6);
  });

  test('AuthProvider supports admin/admin and user/user credentials', () async {
    String? sentEmail;
    String? sentPassword;

    final mockClient = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      sentEmail = body['email'] as String?;
      sentPassword = body['password'] as String?;
      return http.Response(
        jsonEncode({
          'data': {
            'token': 'tok-admin',
            'token_type': 'Bearer',
            'user': {
              'id': 1,
              'name': 'Admin Warkop',
              'email': 'admin@warkop.test',
              'role': 'admin',
            },
          },
        }),
        200,
      );
    });

    final auth = AuthProvider(authService: AuthService(client: mockClient));

    // user / user masuk mode pelanggan tanpa hit /auth/login
    final userOk = await auth.login(email: 'user', password: 'user');
    expect(userOk, isTrue);
    expect(auth.isCustomerMode, isTrue);
    expect(sentEmail, isNull);

    // admin / admin dipetakan ke admin@warkop.test / password
    final adminOk = await auth.login(email: 'admin', password: 'admin');
    expect(adminOk, isTrue);
    expect(auth.isAuthenticated, isTrue);
    expect(auth.user?.isAdmin, isTrue);
    expect(sentEmail, 'admin@warkop.test');
    expect(sentPassword, 'password');
  });

  testWidgets('CustomerShellScreen filters Makanan/Minuman and creates order code', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/public/menu')) {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 3, 'name': 'Nasi Telur Sukses', 'price': 16000, 'available': true},
              {'id': 1, 'name': 'Signature Keycu', 'price': 23000, 'available': true},
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/public/orders')) {
        return http.Response(
          jsonEncode({
            'data': {
              'order_code': 'WS-889900',
              'status': 'pending',
              'customer_name': 'Meja 3',
              'payment_method': 'cash',
              'total_price': 16000,
              'items': [
                {'name': 'Nasi Telur Sukses', 'quantity': 1, 'price': 16000, 'subtotal': 16000},
              ],
            },
          }),
          201,
        );
      }
      return http.Response(jsonEncode({'data': []}), 200);
    });

    final api = ApiService(client: mockClient);
    final auth = AuthProvider();
    await auth.enterCustomerMode();

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ChangeNotifierProvider<CustomerProvider>(
            create: (_) => CustomerProvider(apiService: api),
          ),
        ],
        child: const MaterialApp(home: CustomerShellScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nasi Telur Sukses'), findsOneWidget);
    expect(find.text('Signature Keycu'), findsOneWidget);

    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();
    expect(find.text('Nasi Telur Sukses'), findsOneWidget);
    expect(find.text('Signature Keycu'), findsNothing);

    await tester.tap(find.text('Nasi Telur Sukses'));
    await tester.pumpAndSettle();
    expect(find.text('Pesan Sekarang →'), findsOneWidget);

    await tester.tap(find.text('Pesan Sekarang →'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'Meja 3');
    await tester.tap(find.text('Kirim Pesanan & Dapatkan Nomor'));
    await tester.pumpAndSettle();

    expect(find.text('Nomor Pemesanan Anda'), findsOneWidget);
    expect(find.text('WS-889900'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'CustomerShellScreen renders desktop side order panel in landscape',
    (WidgetTester tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/public/menu')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 3,
                  'name': 'Nasi Telur Sukses',
                  'price': 16000,
                  'available': true,
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/public/orders')) {
          return http.Response(
            jsonEncode({
              'data': {
                'order_code': 'WS-777888',
                'status': 'pending',
                'customer_name': 'Budi Desktop',
                'payment_method': 'cash',
                'total_price': 16000,
                'items': [
                  {
                    'name': 'Nasi Telur Sukses',
                    'quantity': 1,
                    'price': 16000,
                    'subtotal': 16000,
                  },
                ],
              },
            }),
            201,
          );
        }
        return http.Response(jsonEncode({'data': []}), 200);
      });

      final api = ApiService(client: mockClient);
      final auth = AuthProvider();
      await auth.enterCustomerMode();

      await tester.binding.setSurfaceSize(const Size(1200, 800));
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<CustomerProvider>(
              create: (_) => CustomerProvider(apiService: api),
            ),
          ],
          child: const MaterialApp(home: CustomerShellScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pesanan Saya (0)'), findsOneWidget);
      expect(find.text('Pesan Sekarang →'), findsNothing);

      await tester.tap(find.text('Nasi Telur Sukses'));
      await tester.pumpAndSettle();
      expect(find.text('Pesanan Saya (1)'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Budi Desktop');
      await tester.tap(find.text('Kirim Pesanan & Dapatkan Nomor'));
      await tester.pumpAndSettle();

      expect(find.text('Nomor Pemesanan Anda'), findsOneWidget);
      expect(find.text('WS-777888'), findsOneWidget);

      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'ProductManagementScreen allows adding menu with Kategori dropdown',
    (WidgetTester tester) async {
      Map<String, dynamic>? sentPayload;
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/categories')) {
          return http.Response(jsonEncode({'message': 'Not Found'}), 404);
        }
        if (request.method == 'POST' && request.url.path.endsWith('/products')) {
          sentPayload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'data': {
                'id': 99,
                'category_id': null,
                'name': sentPayload!['name'],
                'price': sentPayload!['price'],
                'stock': sentPayload!['stock'],
                'is_active': true,
              },
            }),
            201,
          );
        }
        return http.Response(jsonEncode({'data': []}), 200);
      });

      final store = ProductCategoryStore();
      final provider = ProductProvider(
        apiService: ApiService(client: mockClient),
        categoryStore: store,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ProductProvider>.value(
          value: provider,
          child: const MaterialApp(home: ProductManagementScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();

      // Default dropdown kategori adalah Makanan, ubah ke Minuman lalu kembali ke Makanan
      expect(find.text('Kategori'), findsOneWidget);
      await tester.tap(find.byType(DropdownButton<MenuCategory>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Minuman').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButton<MenuCategory>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Makanan').last);
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Seblak Spesial');
      await tester.enterText(fields.at(1), '18000');
      await tester.pump();
      expect(find.text('18.000'), findsOneWidget);
      await tester.enterText(fields.at(2), '15');
      await tester.enterText(fields.at(3), 'https://example.com/seblak.jpg');

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(sentPayload?['name'], 'Seblak Spesial');
      expect(sentPayload?['price'], 18000);
      expect(sentPayload?['image_url'], 'https://example.com/seblak.jpg');
      expect(sentPayload?.containsKey('category_id'), isFalse);
      expect(provider.products, hasLength(1));
      expect(provider.products.first.resolvedCategory, MenuCategory.food);
      expect(
        const ProductModel(
          id: 50,
          name: 'Ice Banana Milk',
          price: 19000,
          stock: 10,
        ).resolvedAssetImage,
        'assets/images/menu/banana.jpg',
      );
      expect(
        find.textContaining('Makanan • Rp 18.000 • Stok: 15'),
        findsOneWidget,
      );

      // Filter kategori di halaman Kelola Menu & Stok memisahkan Makanan & Minuman
      await tester.tap(find.text('Minuman'));
      await tester.pumpAndSettle();
      expect(find.text('Seblak Spesial'), findsNothing);

      await tester.tap(find.text('Makanan'));
      await tester.pumpAndSettle();
      expect(find.text('Seblak Spesial'), findsOneWidget);
    },
  );

  test('ApiConstants.resolveBaseUrl respects overrideUrl and local defaults', () {
    expect(
      ApiConstants.resolveBaseUrl(
        overrideUrl: 'https://api.warkopsukses.com/api/v1///',
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      'https://api.warkopsukses.com/api/v1',
    );
    expect(
      ApiConstants.resolveBaseUrl(
        overrideUrl: '',
        isWeb: false,
        platform: TargetPlatform.android,
      ),
      'http://10.0.2.2:8000/api/v1',
    );
    expect(
      ApiConstants.resolveBaseUrl(
        overrideUrl: '',
        isWeb: true,
        platform: TargetPlatform.android,
      ),
      'http://127.0.0.1:8000/api/v1',
    );
  });
}
