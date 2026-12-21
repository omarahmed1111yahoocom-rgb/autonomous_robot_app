class CartItemModel {
  final String menuItemId;
  final String name;
  final double price;
  int quantity;
  final String? specialNote;

  CartItemModel({
    required this.menuItemId,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.specialNote,
  });

  double get totalPrice => price * quantity;
}