import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/public_order_model.dart';
import '../../../providers/customer_provider.dart';

/// Halaman pelacakan nomor pemesanan pelanggan (`WS-XXXXXX`) dan statusnya.
class CustomerOrdersScreen extends StatefulWidget {
  const CustomerOrdersScreen({super.key, this.onBackToMenu});

  final VoidCallback? onBackToMenu;

  @override
  State<CustomerOrdersScreen> createState() => _CustomerOrdersScreenState();
}

class _CustomerOrdersScreenState extends State<CustomerOrdersScreen> {
  final _codeCtrl = TextEditingController();
  bool _tracking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CustomerProvider>().refreshAllOrders();
      }
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _trackCode() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;

    setState(() => _tracking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<CustomerProvider>().trackOrder(code);
      _codeCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _tracking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = context.watch<CustomerProvider>();
    final orders = customer.orders;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBackToMenu != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali ke Menu',
                onPressed: widget.onBackToMenu,
              )
            : null,
        title: const Text('Pesanan Saya'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: customer.refreshAllOrders,
            tooltip: 'Perbarui Status',
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          hintText: 'Lacak kode pesanan (mis. WS-XXXXXX)',
                          prefixIcon: Icon(Icons.confirmation_number_outlined),
                        ),
                        onSubmitted: (_) => _trackCode(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _tracking ? null : _trackCode,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(76, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _tracking
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Cek'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: orders.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada pesanan.\nPesan menu terlebih dahulu atau masukkan kode pesanan.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : ListView.separated(
                          itemCount: orders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) =>
                              _CustomerOrderTicketCard(order: orders[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerOrderTicketCard extends StatelessWidget {
  const _CustomerOrderTicketCard({required this.order});

  final PublicOrderModel order;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (order.status) {
      'completed' => (AppColors.successSurface, AppColors.success),
      'accepted' => (AppColors.primaryLight, AppColors.primaryDark),
      'cancelled' => (AppColors.dangerSurface, AppColors.danger),
      _ => (AppColors.warningSurface, AppColors.warning),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderCode,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      Text(
                        '${order.customerName} • ${order.paymentMethod.label}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order.statusLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
            if (order.items.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 10),
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${item.quantity}x ${item.name}'),
                      ),
                      Text(
                        CurrencyFormatter.format(item.subtotal),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Total Tagihan',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                Text(
                  CurrencyFormatter.format(order.totalPrice),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
