import 'package:flutter/foundation.dart';

import '../data/models/transaction_model.dart';
import '../data/services/api_service.dart';

/// Mengelola daftar pesanan masuk dari web pembeli (`pending` & `accepted`)
/// serta pembaruan status pesanan oleh kasir/admin.
class OrderProvider extends ChangeNotifier {
  OrderProvider({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  final ApiService _apiService;
  List<TransactionModel> _orders = [];
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _errorMessage;

  List<TransactionModel> get orders => List.unmodifiable(_orders);
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get errorMessage => _errorMessage;
  int get activeOrderCount => _orders.length;

  Future<void> loadOrders({String? status}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _orders = await _apiService.fetchOrders(status: status);
    } on UnauthorizedException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _orders = [];
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TransactionModel> updateOrderStatus(
    int id, {
    required String status,
    int? payAmount,
  }) async {
    _isUpdating = true;
    notifyListeners();

    try {
      final updated = await _apiService.updateOrderStatus(
        id,
        status: status,
        payAmount: payAmount,
      );
      if (status == 'completed' || status == 'cancelled') {
        _orders = _orders.where((o) => o.id != id).toList();
      } else {
        _orders = _orders.map((o) => o.id == id ? updated : o).toList();
      }
      return updated;
    } finally {
      _isUpdating = false;
      notifyListeners();
    }
  }
}
