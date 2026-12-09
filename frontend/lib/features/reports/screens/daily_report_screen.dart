import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/models/daily_report_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../providers/report_provider.dart';

enum _ReportPeriod { daily, monthly }

/// Halaman ringkasan omset harian & bulanan beserta 5 menu terlaris (Admin).
class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key, this.onBackToMenu});

  final VoidCallback? onBackToMenu;

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  _ReportPeriod _period = _ReportPeriod.daily;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ReportProvider>().loadDailyReport();
      }
    });
  }

  void _onPeriodChanged(_ReportPeriod next) {
    setState(() => _period = next);
    final provider = context.read<ReportProvider>();
    if (next == _ReportPeriod.daily) {
      provider.loadDailyReport();
    } else {
      provider.loadMonthlyReport();
    }
  }

  void _openTransactionHistory(BuildContext context, DailyReportModel? report) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _TransactionHistorySheet(report: report),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportProvider = context.watch<ReportProvider>();
    final report = reportProvider.report;
    final monthly = reportProvider.monthlyReport;

    return Scaffold(
      appBar: AppBar(
        leading: widget.onBackToMenu != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali ke Menu',
                onPressed: widget.onBackToMenu,
              )
            : null,
        title: const Text('Laporan Harian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              if (_period == _ReportPeriod.daily) {
                reportProvider.loadDailyReport();
              } else {
                reportProvider.loadMonthlyReport();
              }
            },
          ),
        ],
      ),
      body: reportProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<_ReportPeriod>(
                        segments: const [
                          ButtonSegment(
                            value: _ReportPeriod.daily,
                            label: Text('Harian'),
                          ),
                          ButtonSegment(
                            value: _ReportPeriod.monthly,
                            label: Text('Bulanan'),
                          ),
                        ],
                        selected: {_period},
                        onSelectionChanged: (set) =>
                            _onPeriodChanged(set.first),
                      ),
                      const SizedBox(height: 14),
                      if (_period == _ReportPeriod.daily) ...[
                        _OmsetSummaryCard(
                          title: 'Total Omset Hari Ini',
                          omset: report?.totalOmset ?? 0,
                          subtitle: report != null
                              ? 'Tanggal: ${report.date}'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            onTap: () =>
                                _openTransactionHistory(context, report),
                            leading: const Icon(
                              Icons.receipt_long,
                              color: AppColors.primary,
                            ),
                            title: const Text(
                              'Total Transaksi',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${report?.totalTransactions ?? 0} Order',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right,
                                  color: AppColors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (report != null &&
                            report.byPaymentMethod.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _PaymentMethodBreakdownCard(
                            methods: report.byPaymentMethod,
                          ),
                        ],
                      ] else ...[
                        _OmsetSummaryCard(
                          title: 'Total Omset Bulan Ini',
                          omset: monthly?.totalOmset ?? 0,
                          subtitle: monthly != null
                              ? 'Bulan: ${monthly.month}'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.receipt_long,
                              color: AppColors.primary,
                            ),
                            title: const Text(
                              'Total Transaksi Bulan Ini',
                              style: TextStyle(fontWeight: FontWeight.w500),
                            ),
                            trailing: Text(
                              '${monthly?.totalTransactions ?? 0} Order',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _TopSellingCard(items: monthly?.topItems ?? const []),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _OmsetSummaryCard extends StatelessWidget {
  const _OmsetSummaryCard({
    required this.title,
    required this.omset,
    this.subtitle,
  });

  final String title;
  final int omset;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.onPrimaryMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            CurrencyFormatter.format(omset),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              style: const TextStyle(
                color: AppColors.onPrimaryMuted,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentMethodBreakdownCard extends StatelessWidget {
  const _PaymentMethodBreakdownCard({required this.methods});

  final List<PaymentMethodSummary> methods;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan Metode Pembayaran',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ...methods.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${m.paymentMethod.label} (${m.transactions}x)'),
                    Text(
                      CurrencyFormatter.format(m.omset),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopSellingCard extends StatelessWidget {
  const _TopSellingCard({required this.items});

  final List<TopSellingItem> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '5 Menu Terlaris',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Text(
                'Belum ada data penjualan bulan ini',
                style: TextStyle(color: AppColors.textSecondary),
              )
            else
              ...items.asMap().entries.map((entry) {
                final rank = entry.key + 1;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 13,
                        backgroundColor: AppColors.primaryLight,
                        child: Text(
                          '$rank',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${item.productName} (${item.totalQty}x)',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(item.totalRevenue),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _TransactionHistorySheet extends StatelessWidget {
  const _TransactionHistorySheet({required this.report});

  final DailyReportModel? report;

  @override
  Widget build(BuildContext context) {
    final transactions = report?.transactions ?? const [];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat Transaksi',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (report != null)
                      Text(
                        'Tanggal: ${report!.date} • ${transactions.length} Order',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            if (transactions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'Belum ada transaksi hari ini',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: transactions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _TransactionHistoryCard(
                      transaction: transactions[index],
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

class _TransactionHistoryCard extends StatelessWidget {
  const _TransactionHistoryCard({required this.transaction});

  final TransactionModel transaction;

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return '-';
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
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
                      transaction.invoiceNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Pukul ${_formatTime(transaction.createdAt)}',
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
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  transaction.paymentMethod.label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          if (transaction.details.isEmpty)
            const Text(
              'Detail item tidak tersedia',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            )
          else
            ...transaction.details.map(
              (detail) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${detail.quantity}x ${detail.productName}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(detail.subtotal),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bayar ${CurrencyFormatter.format(transaction.payAmount)} • Kembali ${CurrencyFormatter.format(transaction.changeAmount)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                CurrencyFormatter.format(transaction.totalPrice),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
