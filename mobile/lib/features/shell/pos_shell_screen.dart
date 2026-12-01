import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/pos_provider.dart';
import '../orders/widgets/web_orders_sheet.dart';
import '../pos/screens/pos_screen.dart';
import '../products/screens/product_management_screen.dart';
import '../reports/screens/daily_report_screen.dart';

/// Kerangka navigasi utama yang menyesuaikan BottomBar (portrait) dan Rail (landscape),
/// serta membatasi akses tab sesuai peran pengguna (`admin` vs `kasir`).
class PosShellScreen extends StatefulWidget {
  const PosShellScreen({super.key});

  @override
  State<PosShellScreen> createState() => _PosShellScreenState();
}

class _PosShellScreenState extends State<PosShellScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().loadOrders();
      }
    });
  }

  void _onTabSelected(int index) {
    setState(() => _selectedIndex = index);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari sesi kasir ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    context.read<PosProvider>().clearCart();
    await context.read<AuthProvider>().logout();
  }

  Widget _buildOrdersButton(BuildContext context, {bool onDark = false}) {
    final orderCount = context.watch<OrderProvider>().activeOrderCount;

    return IconButton(
      tooltip: 'Pesanan Web Masuk',
      onPressed: () => WebOrdersSheet.show(context),
      icon: Badge.count(
        count: orderCount,
        isLabelVisible: orderCount > 0,
        backgroundColor: AppColors.primary,
        child: Icon(
          Icons.receipt_long_outlined,
          color: onDark ? Colors.white70 : AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildPortraitScaffold({
    required Widget currentPage,
    required int selectedIndex,
    required bool isAdmin,
    required String roleLabel,
  }) {
    return Scaffold(
      appBar: selectedIndex == 0
          ? AppBar(
              title: const Text('Warkop Sukses POS'),
              backgroundColor: AppColors.surface,
              actions: [
                _buildOrdersButton(context),
                Chip(
                  label: Text(
                    roleLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                  side: BorderSide.none,
                  backgroundColor: AppColors.primaryLight,
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Keluar',
                  onPressed: () => _confirmLogout(context),
                ),
              ],
            )
          : null,
      body: currentPage,
      bottomNavigationBar: isAdmin
          ? NavigationBar(
              backgroundColor: AppColors.navBackground,
              indicatorColor: AppColors.primaryLight,
              selectedIndex: selectedIndex,
              onDestinationSelected: _onTabSelected,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.point_of_sale_outlined),
                  selectedIcon: Icon(Icons.point_of_sale),
                  label: 'Kasir',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Stok',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bar_chart_outlined),
                  selectedIcon: Icon(Icons.bar_chart),
                  label: 'Laporan',
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildLandscapeScaffold({
    required Widget currentPage,
    required int selectedIndex,
    required bool isAdmin,
  }) {
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (isAdmin)
              NavigationRail(
                backgroundColor: AppColors.slateRail,
                selectedIndex: selectedIndex,
                onDestinationSelected: _onTabSelected,
                labelType: NavigationRailLabelType.all,
                indicatorColor: AppColors.primary,
                selectedIconTheme: const IconThemeData(color: Colors.white),
                unselectedIconTheme: const IconThemeData(color: Colors.white70),
                selectedLabelTextStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelTextStyle: const TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                ),
                leading: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircleAvatar(
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.coffee, color: Colors.white),
                  ),
                ),
                trailing: Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildOrdersButton(context, onDark: true),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: IconButton(
                          icon: const Icon(Icons.logout, color: Colors.white70),
                          tooltip: 'Keluar',
                          onPressed: () => _confirmLogout(context),
                        ),
                      ),
                    ],
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.point_of_sale_outlined),
                    selectedIcon: Icon(Icons.point_of_sale),
                    label: Text('POS'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.inventory_2_outlined),
                    selectedIcon: Icon(Icons.inventory_2),
                    label: Text('Stok'),
                  ),
                  NavigationDestinationAdapter.laporan,
                ],
              )
            else
              Container(
                width: 72,
                color: AppColors.slateRail,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.primary,
                      child: Icon(Icons.coffee, color: Colors.white),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.point_of_sale,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'POS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    _buildOrdersButton(context, onDark: true),
                    IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white70),
                      tooltip: 'Keluar',
                      onPressed: () => _confirmLogout(context),
                    ),
                  ],
                ),
              ),
            Expanded(child: currentPage),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.user?.isAdmin ?? false;
    final roleLabel = isAdmin ? 'Admin' : 'Kasir';

    final pages = <Widget>[
      const PosScreen(),
      if (isAdmin)
        ProductManagementScreen(onBackToMenu: () => _onTabSelected(0)),
      if (isAdmin) DailyReportScreen(onBackToMenu: () => _onTabSelected(0)),
    ];

    final safeIndex = _selectedIndex < pages.length ? _selectedIndex : 0;
    final currentPage = pages[safeIndex];

    return ResponsiveLayout(
      portrait: _buildPortraitScaffold(
        currentPage: currentPage,
        selectedIndex: safeIndex,
        isAdmin: isAdmin,
        roleLabel: roleLabel,
      ),
      landscape: _buildLandscapeScaffold(
        currentPage: currentPage,
        selectedIndex: safeIndex,
        isAdmin: isAdmin,
      ),
    );
  }
}

class NavigationDestinationAdapter {
  static const laporan = NavigationRailDestination(
    icon: Icon(Icons.bar_chart_outlined),
    selectedIcon: Icon(Icons.bar_chart),
    label: Text('Laporan'),
  );
}
