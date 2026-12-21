class KitchenStaffModel {
  final String userId;
  final String restaurantId;
  final String? station;

  KitchenStaffModel({
    required this.userId,
    required this.restaurantId,
    this.station,
  });

  factory KitchenStaffModel.fromJson(Map<String, dynamic> json) {
    return KitchenStaffModel(
      userId: json['user_id'] as String,
      restaurantId: json['restaurant_id'] as String,
      station: json['station'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'restaurant_id': restaurantId,
      'station': station,
    };
  }
}