import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/customer_provider.dart';
import 'customer_menu_screen.dart';
import 'customer_orders_screen.dart';

/// Kerangka navigasi mode pelanggan (Menu Pesan + Status Nomor Pemesanan).
class CustomerShellScreen extends StatefulWidget {
  const CustomerShellScreen({super.key});

  @override
  State<CustomerShellScreen> createState() => _CustomerShellScreenState();
}

class _CustomerShellScreenState extends State<CustomerShellScreen> {
  int _selectedIndex = 0;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar Mode Pelanggan'),
        content: const Text('Kembali ke halaman login?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<CustomerProvider>().clearCart();
    await context.read<AuthProvider>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final orderCount = context.watch<CustomerProvider>().orders.length;

    final pages = [
      CustomerMenuScreen(
        onOrderTracked: () => setState(() => _selectedIndex = 1),
      ),
      CustomerOrdersScreen(
        onBackToMenu: () => setState(() => _selectedIndex = 0),
      ),
    ];
    final currentPage = pages[_selectedIndex];

    return ResponsiveLayout(
      portrait: Scaffold(
        appBar: _selectedIndex == 0
            ? AppBar(
                title: const Text('Warkop Sukses'),
                backgroundColor: AppColors.surface,
                actions: [
                  const Chip(
                    label: Text(
                      'Pelanggan',
                      style: TextStyle(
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
        bottomNavigationBar: NavigationBar(
          backgroundColor: AppColors.navBackground,
          indicatorColor: AppColors.primaryLight,
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.restaurant_menu_outlined),
              selectedIcon: Icon(Icons.restaurant_menu),
              label: 'Menu',
            ),
            NavigationDestination(
              icon: Badge.count(
                count: orderCount,
                isLabelVisible: orderCount > 0,
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.confirmation_number_outlined),
              ),
              selectedIcon: Badge.count(
                count: orderCount,
                isLabelVisible: orderCount > 0,
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.confirmation_number),
              ),
              label: 'Pesanan',
            ),
          ],
        ),
      ),
      landscape: Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              NavigationRail(
                backgroundColor: AppColors.slateRail,
                selectedIndex: _selectedIndex,
                onDestinationSelected: (i) => setState(() => _selectedIndex = i),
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
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: IconButton(
                        icon: const Icon(Icons.logout, color: Colors.white70),
                        tooltip: 'Keluar',
                        onPressed: () => _confirmLogout(context),
                      ),
                    ),
                  ),
                ),
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.restaurant_menu_outlined),
                    selectedIcon: Icon(Icons.restaurant_menu),
                    label: Text('Menu'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.confirmation_number_outlined),
                    selectedIcon: Icon(Icons.confirmation_number),
                    label: Text('Pesanan'),
                  ),
                ],
              ),
              Expanded(child: currentPage),
            ],
          ),
        ),
      ),
    );
  }
}
