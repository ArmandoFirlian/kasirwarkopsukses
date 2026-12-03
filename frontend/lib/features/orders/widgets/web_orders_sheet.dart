import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/transaction_model.dart';
import '../../../providers/order_provider.dart';
import '../../../providers/product_provider.dart';

/// Bottom sheet untuk mengelola pesanan masuk dari web pembeli (`pending` / `accepted`).
class WebOrdersSheet extends StatefulWidget {
  const WebOrdersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const WebOrdersSheet(),
    );
  }

  @override
  State<WebOrdersSheet> createState() => _WebOrdersSheetState();
}

class _WebOrdersSheetState extends State<WebOrdersSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderProvider>().loadOrders();
      }
    });
  }

  Future<void> _acceptOrder(TransactionModel order) async {
    final id = order.id;
    if (id == null) return;
    await _runAction(
      () => context.read<OrderProvider>().updateOrderStatus(
        id,
        status: 'accepted',
      ),
      successMessage: 'Pesanan ${order.orderCode ?? order.invoiceNumber} diterima',
    );
  }

  Future<void> _cancelOrder(TransactionModel order) async {
    final id = order.id;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Pesanan'),
        content: Text(
          'Batalkan pesanan ${order.orderCode ?? order.invoiceNumber}? Stok menu akan dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Batalkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _runAction(
      () => context.read<OrderProvider>().updateOrderStatus(
        id,
        status: 'cancelled',
      ),
      successMessage: 'Pesanan dibatalkan & stok dikembalikan',
      refreshProducts: true,
    );
  }

  Future<void> _completeOrder(TransactionModel order) async {
    final id = order.id;
    if (id == null) return;

    int? payAmount;
    if (order.paymentMethod == PaymentMethod.qris) {
      payAmount = order.totalPrice;
    } else {
      payAmount = await showDialog<int>(
        context: context,
        builder: (_) => _CashOrderPaymentDialog(totalPrice: order.totalPrice),
      );
      if (payAmount == null || !mounted) return;
    }

    await _runAction(
      () => context.read<OrderProvider>().updateOrderStatus(
        id,
        status: 'completed',
        payAmount: payAmount,
      ),
      successMessage: 'Pesanan ${order.orderCode ?? order.invoiceNumber} selesai!',
    );
  }

  Future<void> _runAction(
    Future<TransactionModel> Function() action, {
    required String successMessage,
    bool refreshProducts = false,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final productProvider = context.read<ProductProvider>();

    try {
      await action();
      if (refreshProducts) {
        await productProvider.loadProducts();
      }
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(successMessage)));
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
    final orderProvider = context.watch<OrderProvider>();
    final orders = orderProvider.orders;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.8;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pesanan Web Masuk',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        '${orders.length} pesanan aktif',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => orderProvider.loadOrders(),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryLight,
                    foregroundColor: AppColors.primary,
                  ),
                  icon: const Icon(Icons.refresh, size: 20),
                  tooltip: 'Muat Ulang',
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            if (orderProvider.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (orders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    const Icon(
                      Icons.inbox_outlined,
                      size: 40,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      orderProvider.errorMessage ??
                          'Belum ada pesanan web yang masuk',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: orders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _WebOrderCard(
                      order: order,
                      isUpdating: orderProvider.isUpdating,
                      onAccept: () => _acceptOrder(order),
                      onComplete: () => _completeOrder(order),
                      onCancel: () => _cancelOrder(order),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WebOrderCard extends StatelessWidget {
  const _WebOrderCard({
    required this.order,
    required this.isUpdating,
    required this.onAccept,
    required this.onComplete,
    required this.onCancel,
  });

  final TransactionModel order;
  final bool isUpdating;
  final VoidCallback onAccept;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isPending = order.status == 'pending';
    final statusLabel = isPending ? 'Menunggu' : 'Diproses';
    final statusBg = isPending
        ? AppColors.warningSurface
        : AppColors.primaryLight;
    final statusColor = isPending
        ? AppColors.warning
        : AppColors.primaryDark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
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
                      '${order.orderCode ?? order.invoiceNumber} • ${order.customerName ?? "Pelanggan Web"}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.paymentMethod.label,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          ...order.details.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${d.quantity}x ${d.productName}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(d.subtotal),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Tagihan',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                CurrencyFormatter.format(order.totalPrice),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isUpdating ? null : onCancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Batalkan'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: isUpdating
                      ? null
                      : (isPending ? onAccept : onComplete),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(isPending ? 'Terima' : 'Selesaikan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CashOrderPaymentDialog extends StatefulWidget {
  const _CashOrderPaymentDialog({required this.totalPrice});

  final int totalPrice;

  @override
  State<_CashOrderPaymentDialog> createState() =>
      _CashOrderPaymentDialogState();
}

class _CashOrderPaymentDialogState extends State<_CashOrderPaymentDialog> {
  final _payCtrl = TextEditingController();

  @override
  void dispose() {
    _payCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final raw = _payCtrl.text.replaceAll('.', '');
    final pay = int.tryParse(raw);
    final isValid = pay != null && pay >= widget.totalPrice;
    final change = (pay ?? 0) - widget.totalPrice;

    return AlertDialog(
      title: const Text('Pembayaran Tunai'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Total: ${CurrencyFormatter.format(widget.totalPrice)}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _payCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              ThousandsSeparatorInputFormatter(),
            ],
            decoration: const InputDecoration(labelText: 'Uang Diterima (Rp)'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isValid
                  ? AppColors.successSurface
                  : AppColors.dangerSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Kembalian'),
                Text(
                  CurrencyFormatter.format(isValid ? change : 0),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isValid ? AppColors.success : AppColors.danger,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: isValid ? () => Navigator.of(context).pop(pay) : null,
          child: const Text('Proses'),
        ),
      ],
    );
  }
}
