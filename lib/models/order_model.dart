class OrderItemDetailModel {
  final String id;
  final String menuItemId;
  final String menuItemName;
  final int quantity;
  final double unitPrice;
  final String? specialNote;

  OrderItemDetailModel({
    required this.id,
    required this.menuItemId,
    required this.menuItemName,
    required this.quantity,
    required this.unitPrice,
    this.specialNote,
  });

  factory OrderItemDetailModel.fromJson(Map<String, dynamic> json) {
    // Expects menu_items joined in via Supabase's nested select syntax,
    // e.g. .select('*, menu_items(name)')
    final menuItem = json['menu_items'] as Map<String, dynamic>?;
    return OrderItemDetailModel(
      id: json['id'] as String,
      menuItemId: json['menu_item_id'] as String,
      menuItemName: menuItem?['name'] as String? ?? 'Unknown item',
      quantity: json['quantity'] as int? ?? 1,
      unitPrice: (json['unit_price'] as num).toDouble(),
      specialNote: json['special_note'] as String?,
    );
  }
}

class OrderModel {
  final String id;
  final String restaurantId;
  final String? customerId;
  final String tableId;
  final String tableNumber;
  final String status;
  final String? specialComments;
  final String source;
  final DateTime createdAt;
  final List<OrderItemDetailModel> items;

  OrderModel({
    required this.id,
    required this.restaurantId,
    this.customerId,
    required this.tableId,
    required this.tableNumber,
    required this.status,
    this.specialComments,
    required this.source,
    required this.createdAt,
    this.items = const [],
  });

  double get total =>
      items.fold(0.0, (sum, item) => sum + item.unitPrice * item.quantity);

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final table = json['tables'] as Map<String, dynamic>?;
    final itemsRaw = json['order_items'] as List?;

    return OrderModel(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String,
      customerId: json['customer_id'] as String?,
      tableId: json['table_id'] as String,
      tableNumber: table?['table_number'] as String? ?? '-',
      status: json['status'] as String? ?? 'pending',
      specialComments: json['special_comments'] as String?,
      source: json['source'] as String? ?? 'app',
      createdAt: DateTime.parse(json['created_at'] as String),
      items: itemsRaw
              ?.map((e) =>
                  OrderItemDetailModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
