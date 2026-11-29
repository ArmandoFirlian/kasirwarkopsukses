import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kasir_warkop_mobile/data/models/product_model.dart';
import 'package:kasir_warkop_mobile/data/services/api_service.dart';
import 'package:kasir_warkop_mobile/data/services/auth_service.dart';
import 'package:kasir_warkop_mobile/features/auth/screens/login_screen.dart';
import 'package:kasir_warkop_mobile/features/shell/pos_shell_screen.dart';
import 'package:kasir_warkop_mobile/providers/auth_provider.dart';
import 'package:kasir_warkop_mobile/providers/pos_provider.dart';
import 'package:kasir_warkop_mobile/providers/product_provider.dart';
import 'package:kasir_warkop_mobile/providers/report_provider.dart';
import 'package:provider/provider.dart';

class _StubProductProvider extends ProductProvider {
  @override
  bool get isDemoMode => true;

  @override
  Future<void> loadProducts() async {}
}

class _StubReportProvider extends ReportProvider {
  @override
  Future<void> loadDailyReport() async {}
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

  test('ApiService sends Bearer token and triggers onUnauthorized on 401', () async {
    String? capturedAuth;
    String? capturedAccept;
    var unauthorizedCalled = false;

    final client = MockClient((request) async {
      capturedAuth = request.headers['Authorization'];
      capturedAccept = request.headers['Accept'];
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

    final products = await api.fetchProducts();
    expect(products, isEmpty);
    expect(capturedAuth, 'Bearer test-token-123');
    expect(capturedAccept, 'application/json');
    expect(unauthorizedCalled, isFalse);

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

    // Verify persisted in FlutterSecureStorage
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
