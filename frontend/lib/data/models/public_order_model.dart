import 'transaction_model.dart';

int _parseInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) {
    return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? 0;
  }
  return 0;
}

/// Rincian item pada pesanan pelanggan (`/api/v1/public/orders`).
class PublicOrderItem {
  const PublicOrderItem({
    required this.name,
    required this.quantity,
    required this.price,
    required this.subtotal,
  });

  factory PublicOrderItem.fromJson(Map<String, dynamic> json) {
    return PublicOrderItem(
      name: json['name'] as String,
      quantity: _parseInt(json['quantity']),
      price: _parseInt(json['price']),
      subtotal: _parseInt(json['subtotal']),
    );
  }

  final String name;
  final int quantity;
  final int price;
  final int subtotal;
}

/// Model respons pesanan pelanggan beserta kode antrian (`order_code`).
class PublicOrderModel {
  const PublicOrderModel({
    required this.orderCode,
    required this.status,
    required this.customerName,
    required this.paymentMethod,
    required this.totalPrice,
    this.createdAt,
    this.items = const [],
  });

  factory PublicOrderModel.fromJson(Map<String, dynamic> json) {
    final methodStr = (json['payment_method'] ?? 'cash') as String;
    final rawItems = json['items'] as List<dynamic>? ?? const [];

    return PublicOrderModel(
      orderCode: json['order_code'] as String,
      status: (json['status'] ?? 'pending') as String,
      customerName: (json['customer_name'] ?? '-') as String,
      paymentMethod: methodStr == 'qris'
          ? PaymentMethod.qris
          : PaymentMethod.cash,
      totalPrice: _parseInt(json['total_price']),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)?.toLocal()
          : null,
      items: rawItems
          .map((e) => PublicOrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String orderCode;
  final String status;
  final String customerName;
  final PaymentMethod paymentMethod;
  final int totalPrice;
  final DateTime? createdAt;
  final List<PublicOrderItem> items;

  String get statusLabel => switch (status) {
    'pending' => 'Menunggu Konfirmasi',
    'accepted' => 'Sedang Disiapkan',
    'completed' => 'Selesai',
    'cancelled' => 'Dibatalkan',
    _ => status,
  };
}
