import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/services/api_service.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/customer/screens/customer_shell_screen.dart';
import 'features/shell/pos_shell_screen.dart';
import 'providers/auth_provider.dart';
import 'providers/customer_provider.dart';
import 'providers/order_provider.dart';
import 'providers/pos_provider.dart';
import 'providers/product_provider.dart';
import 'providers/report_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSize = 40;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 20 << 20;
  runApp(const KasirWarkopApp());
}

/// Root widget aplikasi POS Warkop Sukses.
class KasirWarkopApp extends StatefulWidget {
  const KasirWarkopApp({super.key});

  @override
  State<KasirWarkopApp> createState() => _KasirWarkopAppState();
}

class _KasirWarkopAppState extends State<KasirWarkopApp> {
  late final AuthProvider _authProvider;
  late final ApiService _apiService;

  @override
  void initState() {
    super.initState();
    _authProvider = AuthProvider()..loadAuthState();
    _apiService = ApiService(
      tokenProvider: () => _authProvider.token,
      onUnauthorized: () => _authProvider.forceLogout(),
    );
  }

  @override
  void dispose() {
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider(
          create: (_) => ProductProvider(apiService: _apiService),
        ),
        ChangeNotifierProvider(
          create: (_) => PosProvider(apiService: _apiService),
        ),
        ChangeNotifierProvider(
          create: (_) => OrderProvider(apiService: _apiService),
        ),
        ChangeNotifierProvider(
          create: (_) => ReportProvider(apiService: _apiService),
        ),
        ChangeNotifierProvider(
          create: (_) => CustomerProvider(apiService: _apiService),
        ),
      ],
      child: MaterialApp(
        title: 'Kasir Warkop Sukses',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            return switch (auth.status) {
              AuthStatus.unknown => const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
              AuthStatus.authenticated => const PosShellScreen(),
              AuthStatus.customer => const CustomerShellScreen(),
              AuthStatus.unauthenticated => const LoginScreen(),
            };
          },
        ),
      ),
    );
  }
}
