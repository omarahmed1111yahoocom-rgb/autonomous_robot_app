class ReservationModel {
  final String id;
  final String restaurantId;
  final String? customerId;
  final String tableId;
  final String tableNumber;
  final int partySize;
  final DateTime reservedAt;
  final String status;
  final String? notes;
  final DateTime createdAt;

  ReservationModel({
    required this.id,
    required this.restaurantId,
    this.customerId,
    required this.tableId,
    required this.tableNumber,
    required this.partySize,
    required this.reservedAt,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  factory ReservationModel.fromJson(Map<String, dynamic> json) {
    final table = json['tables'] as Map<String, dynamic>?;

    return ReservationModel(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String,
      customerId: json['customer_id'] as String?,
      tableId: json['table_id'] as String,
      tableNumber: table?['table_number'] as String? ?? '-',
      partySize: json['party_size'] as int? ?? 1,
      reservedAt: DateTime.parse(json['reserved_at'] as String),
      status: json['status'] as String? ?? 'pending',
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
