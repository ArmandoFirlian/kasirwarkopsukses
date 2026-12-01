import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasir_warkop_mobile/data/models/daily_report_model.dart';
import 'package:kasir_warkop_mobile/data/models/product_model.dart';
import 'package:kasir_warkop_mobile/data/models/transaction_model.dart';
import 'package:kasir_warkop_mobile/data/services/api_service.dart';
import 'package:kasir_warkop_mobile/data/services/auth_service.dart';
import 'package:kasir_warkop_mobile/features/auth/screens/login_screen.dart';
import 'package:kasir_warkop_mobile/features/shell/pos_shell_screen.dart';
import 'package:kasir_warkop_mobile/providers/auth_provider.dart';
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
    expect(find.text('Email tidak boleh kosong'), findsOneWidget);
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
}
