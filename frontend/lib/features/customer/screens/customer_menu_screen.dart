import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/public_order_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../providers/customer_provider.dart';
import '../../pos/widgets/product_grid_card.dart';

/// Halaman pemesanan mandiri pelanggan (ala self-order) dengan filter Makanan/Minuman.
class CustomerMenuScreen extends StatefulWidget {
  const CustomerMenuScreen({super.key, required this.onOrderTracked});

  final VoidCallback onOrderTracked;

  @override
  State<CustomerMenuScreen> createState() => _CustomerMenuScreenState();
}

class _CustomerMenuScreenState extends State<CustomerMenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CustomerProvider>().loadMenu();
      }
    });
  }

  Future<void> _openOrderSheet(BuildContext context) async {
    final created = await showModalBottomSheet<PublicOrderModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _CustomerCheckoutSheet(),
    );

    if (created == null || !context.mounted) return;
    await _showOrderTicketDialog(context, created);
  }

  Future<void> _showOrderTicketDialog(
    BuildContext context,
    PublicOrderModel order,
  ) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Nomor Pemesanan Anda',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    order.orderCode,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Atas nama: ${order.customerName}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Total: ${CurrencyFormatter.format(order.totalPrice)} (${order.paymentMethod.label})',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              order.paymentMethod == PaymentMethod.cash
                  ? 'Silakan menuju kasir dan sebutkan kode pesanan untuk pembayaran tunai.'
                  : 'Tunjukkan kode pesanan ini di kasir untuk pemindaian QRIS.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onOrderTracked();
            },
            child: const Text('Pantau Status'),
          ),
        ],
      ),
    );
  }

  Widget _buildCatalog(BuildContext context) {
    final customer = context.watch<CustomerProvider>();
    final products = customer.filteredMenu;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: customer.setSearchQuery,
                  decoration: const InputDecoration(
                    hintText: 'Cari makanan atau minuman...',
                    prefixIcon: Icon(
                      Icons.search,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  onPressed: customer.loadMenu,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: AppColors.primary,
                    shape: const CircleBorder(),
                  ),
                  icon: const Icon(Icons.refresh, size: 20),
                  tooltip: 'Muat Ulang Menu',
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            child: Row(
              children: MenuCategory.values.map((category) {
                final isSelected = category == customer.selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category.label),
                    selected: isSelected,
                    onSelected: (_) => customer.setCategory(category),
                    selectedColor: AppColors.primaryLight,
                    backgroundColor: AppColors.surface,
                    showCheckmark: false,
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primaryDark
                          : AppColors.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        if (customer.isDemoMode)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.warningSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.warningBorder),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.warning),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mode Preview Offline — Server Laravel belum aktif',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: customer.isLoading
              ? const Center(child: CircularProgressIndicator())
              : products.isEmpty
              ? const Center(
                  child: Text(
                    'Menu tidak ditemukan',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = ResponsiveLayout.calculateGridColumns(
                      constraints.maxWidth,
                    );
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: ResponsiveLayout.gridTileExtent,
                      ),
                      itemCount: products.length,
                      itemBuilder: (context, index) {
                        final product = products[index];
                        final match = customer.cart.where(
                          (e) => e.product.id == product.id,
                        );
                        final qty = match.isEmpty ? 0 : match.first.quantity;
                        return ProductGridCard(
                          product: product,
                          quantityInCart: qty,
                          showExactStock: false,
                          onAdd: () => customer.addToCart(product),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = context.watch<CustomerProvider>();

    return ResponsiveLayout(
      portrait: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: customer.totalItems > 0 ? 84 : 0),
            child: _buildCatalog(context),
          ),
          if (customer.totalItems > 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(16),
                color: AppColors.slateRail,
                child: InkWell(
                  onTap: () => _openOrderSheet(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 15,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            '${customer.totalItems}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            CurrencyFormatter.format(customer.subtotal),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const Text(
                          'Pesan Sekarang →',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      landscape: Row(
        children: [
          Expanded(child: _buildCatalog(context)),
          SizedBox(
            width: ResponsiveLayout.sidePanelWidth,
            child: _CustomerSideOrderPanel(
              onOrderCreated: (order) => _showOrderTicketDialog(context, order),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerSideOrderPanel extends StatefulWidget {
  const _CustomerSideOrderPanel({required this.onOrderCreated});

  final ValueChanged<PublicOrderModel> onOrderCreated;

  @override
  State<_CustomerSideOrderPanel> createState() =>
      _CustomerSideOrderPanelState();
}

class _CustomerSideOrderPanelState extends State<_CustomerSideOrderPanel> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final customer = context.read<CustomerProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      final order = await customer.submitOrder(_nameCtrl.text);
      if (!mounted) return;
      _nameCtrl.clear();
      widget.onOrderCreated(order);
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = context.watch<CustomerProvider>();

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Pesanan Saya (${customer.totalItems})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (customer.cart.isNotEmpty)
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppColors.danger,
                    ),
                    tooltip: 'Kosongkan Keranjang',
                    onPressed: customer.clearCart,
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: customer.cart.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Belum ada menu dipilih',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: customer.cart.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = customer.cart[index];
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.format(item.subtotal),
                                    style: const TextStyle(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                              ),
                              onPressed: () =>
                                  customer.updateQuantity(item.product.id, -1),
                            ),
                            Text(
                              '${item.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                              ),
                              onPressed: () =>
                                  customer.updateQuantity(item.product.id, 1),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Pemesan / Nomor Meja',
                      hintText: 'Contoh: Budi - Meja 3',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama pemesan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<PaymentMethod>(
                    segments: PaymentMethod.values
                        .map(
                          (m) => ButtonSegment(value: m, label: Text(m.label)),
                        )
                        .toList(),
                    selected: {customer.paymentMethod},
                    onSelectionChanged: (set) =>
                        customer.setPaymentMethod(set.first),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Total Pembayaran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(customer.subtotal),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: customer.isSubmitting || customer.cart.isEmpty
                        ? null
                        : _submit,
                    child: customer.isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Kirim Pesanan & Dapatkan Nomor',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerCheckoutSheet extends StatefulWidget {
  const _CustomerCheckoutSheet();

  @override
  State<_CustomerCheckoutSheet> createState() => _CustomerCheckoutSheetState();
}

class _CustomerCheckoutSheetState extends State<_CustomerCheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final customer = context.read<CustomerProvider>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final order = await customer.submitOrder(_nameCtrl.text);
      if (mounted) {
        nav.pop(order);
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = context.watch<CustomerProvider>();
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Pesanan Saya (${customer.totalItems})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (customer.cart.isNotEmpty)
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.danger,
                      ),
                      onPressed: () {
                        customer.clearCart();
                        Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: customer.cart.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = customer.cart[index];
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.product.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(item.subtotal),
                                  style: const TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              size: 20,
                            ),
                            onPressed: () =>
                                customer.updateQuantity(item.product.id, -1),
                          ),
                          Text(
                            '${item.quantity}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.add_circle_outline,
                              size: 20,
                            ),
                            onPressed: () =>
                                customer.updateQuantity(item.product.id, 1),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Pemesan / Nomor Meja',
                  hintText: 'Contoh: Budi - Meja 3',
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Nama pemesan wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              SegmentedButton<PaymentMethod>(
                segments: PaymentMethod.values
                    .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                    .toList(),
                selected: {customer.paymentMethod},
                onSelectionChanged: (set) => customer.setPaymentMethod(set.first),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Total Pembayaran',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(customer.subtotal),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: customer.isSubmitting || customer.cart.isEmpty
                    ? null
                    : _submit,
                child: customer.isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('Kirim Pesanan & Dapatkan Nomor'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
