import 'package:flutter/foundation.dart';
import '../../data/models/models.dart';
import '../network/api_service.dart';
import '../utils/date_utils.dart';
import 'local_notification_service.dart';

/// Shared shopping cart state across Member Dashboard, Store Tab, and Product Details.
class MemberCartService extends ChangeNotifier {
  MemberCartService._();
  static final MemberCartService instance = MemberCartService._();

  final Map<int, CartItem> _items = {};

  List<CartItem> get items => List.unmodifiable(_items.values);

  int get totalCount =>
      _items.values.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount =>
      _items.values.fold(0.0, (sum, item) => sum + item.lineTotal);

  int quantityFor(int productId) => _items[productId]?.quantity ?? 0;

  void addProduct(Product product, {int quantity = 1}) {
    if (quantity <= 0) return;
    final existing = _items[product.id];
    if (existing != null) {
      final maxQty = product.stock > 0 ? product.stock : existing.quantity + quantity;
      final nextQty = (existing.quantity + quantity).clamp(1, maxQty);
      _items[product.id] = existing.copyWith(quantity: nextQty);
    } else {
      final maxQty = product.stock > 0 ? product.stock : quantity;
      _items[product.id] = CartItem(
        product: product,
        quantity: quantity.clamp(1, maxQty),
      );
    }
    notifyListeners();
  }

  void updateQuantity(int productId, int quantity) {
    final existing = _items[productId];
    if (existing == null) return;
    if (quantity <= 0) {
      _items.remove(productId);
    } else {
      final maxQty = existing.product.stock > 0 ? existing.product.stock : quantity;
      _items[productId] = existing.copyWith(quantity: quantity.clamp(1, maxQty));
    }
    notifyListeners();
  }

  void removeProduct(int productId) {
    if (_items.remove(productId) != null) {
      notifyListeners();
    }
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }

  List<Map<String, dynamic>> toRequestCartPayload() =>
      _items.values.map((item) => item.toRequestMap()).toList();

  /// Submits items to `POST member-portal/request-product` so the related gym owner
  /// receives an order record and push/dashboard notification.
  Future<SimpleResponse> submitProductRequest({
    required int memberId,
    required List<CartItem> items,
    bool clearCartOnSuccess = false,
  }) async {
    if (items.isEmpty) {
      return SimpleResponse(success: false, message: 'No items selected.');
    }

    final totalQty = items.fold<int>(0, (s, e) => s + e.quantity);
    final totalAmt = items.fold<double>(0.0, (s, e) => s + e.lineTotal);
    final targetMemberId = memberId > 0 ? memberId : 1;

    final res = await ApiService.instance.requestProduct({
      'member_id': targetMemberId,
      'cart': items.map((e) => e.toRequestMap()).toList(),
    });

    if (res.success) {
      if (clearCartOnSuccess) {
        clear();
      }
      try {
        await LocalNotificationService.instance.showAlertNotification(
          title: 'Product Request Sent',
          message:
              '$totalQty item(s) totaling ${AppDateUtils.formatINR(totalAmt.toInt(), decimals: 0)} sent to your gym owner desk.',
        );
      } catch (_) {
        // Non-fatal in test or simulator environments.
      }
    }
    return res;
  }
}
