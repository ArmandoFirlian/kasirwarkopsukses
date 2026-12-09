import 'transaction_model.dart';

int _parseInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? 0;
  }
  return 0;
}

/// Ringkasan transaksi per metode pembayaran (Cash / QRIS) pada laporan harian.
class PaymentMethodSummary {
  const PaymentMethodSummary({
    required this.paymentMethod,
    required this.transactions,
    required this.omset,
  });

  factory PaymentMethodSummary.fromJson(Map<String, dynamic> json) {
    final methodStr = (json['payment_method'] ?? 'cash') as String;
    return PaymentMethodSummary(
      paymentMethod: methodStr == 'qris'
          ? PaymentMethod.qris
          : PaymentMethod.cash,
      transactions: _parseInt(json['transactions']),
      omset: _parseInt(json['omset']),
    );
  }

  final PaymentMethod paymentMethod;
  final int transactions;
  final int omset;
}

/// Model ringkasan laporan penjualan harian beserta daftar transaksinya.
class DailyReportModel {
  const DailyReportModel({
    required this.date,
    required this.totalOmset,
    required this.totalTransactions,
    this.byPaymentMethod = const [],
    this.transactions = const [],
  });

  factory DailyReportModel.fromJson(Map<String, dynamic> json) {
    final rawTransactions = json['transactions'] as List<dynamic>? ?? const [];
    final rawByMethod =
        json['by_payment_method'] as List<dynamic>? ?? const [];

    return DailyReportModel(
      date: json['date'] as String,
      totalOmset: _parseInt(json['total_omset']),
      totalTransactions: _parseInt(json['total_transactions']),
      byPaymentMethod: rawByMethod
          .map((e) => PaymentMethodSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      transactions: rawTransactions
          .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String date;
  final int totalOmset;
  final int totalTransactions;
  final List<PaymentMethodSummary> byPaymentMethod;
  final List<TransactionModel> transactions;
}

/// Item menu terlaris pada laporan bulanan.
class TopSellingItem {
  const TopSellingItem({
    required this.productId,
    required this.productName,
    required this.totalQty,
    required this.totalRevenue,
  });

  factory TopSellingItem.fromJson(Map<String, dynamic> json) {
    final productJson = json['product'] as Map<String, dynamic>?;
    final productId = _parseInt(json['product_id']);
    return TopSellingItem(
      productId: productId,
      productName:
          (productJson?['name'] as String?) ?? 'Produk #$productId',
      totalQty: _parseInt(json['total_qty']),
      totalRevenue: _parseInt(json['total_revenue']),
    );
  }

  final int productId;
  final String productName;
  final int totalQty;
  final int totalRevenue;
}

/// Model ringkasan laporan penjualan bulanan dan 5 menu terlaris.
class MonthlyReportModel {
  const MonthlyReportModel({
    required this.month,
    required this.totalOmset,
    required this.totalTransactions,
    this.topItems = const [],
  });

  factory MonthlyReportModel.fromJson(Map<String, dynamic> json) {
    final rawTop = json['top_items'] as List<dynamic>? ?? const [];
    return MonthlyReportModel(
      month: json['month'] as String,
      totalOmset: _parseInt(json['total_omset']),
      totalTransactions: _parseInt(json['total_transactions']),
      topItems: rawTop
          .map((e) => TopSellingItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String month;
  final int totalOmset;
  final int totalTransactions;
  final List<TopSellingItem> topItems;
}
