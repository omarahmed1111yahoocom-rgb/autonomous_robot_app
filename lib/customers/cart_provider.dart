import 'package:autonomous_waiter/models/cart_item_mocel.dart';
import 'package:flutter/foundation.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItemModel> _items = [];

  List<CartItemModel> get items => List.unmodifiable(_items);

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      _items.fold(0.0, (sum, item) => sum + item.totalPrice);

  void addItem({
    required String menuItemId,
    required String name,
    required double price,
  }) {
    final existingIndex =
        _items.indexWhere((item) => item.menuItemId == menuItemId);

    if (existingIndex != -1) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItemModel(
        menuItemId: menuItemId,
        name: name,
        price: price,
      ));
    }
    notifyListeners();
  }

  void removeOneOf(String menuItemId) {
    final existingIndex =
        _items.indexWhere((item) => item.menuItemId == menuItemId);

    if (existingIndex != -1) {
      if (_items[existingIndex].quantity > 1) {
        _items[existingIndex].quantity--;
      } else {
        _items.removeAt(existingIndex);
      }
      notifyListeners();
    }
  }

  int quantityOf(String menuItemId) {
    final item = _items.firstWhere(
      (item) => item.menuItemId == menuItemId,
      orElse: () => CartItemModel(
        menuItemId: '',
        name: '',
        price: 0,
        quantity: 0,
      ),
    );
    return item.quantity;
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}