class AdminModel {
  final String userId;
  final String restaurantId;

  AdminModel({
    required this.userId,
    required this.restaurantId,
  });

  factory AdminModel.fromJson(Map<String, dynamic> json) {
    return AdminModel(
      userId: json['user_id'] as String,
      restaurantId: json['restaurant_id'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'restaurant_id': restaurantId,
    };
  }
}