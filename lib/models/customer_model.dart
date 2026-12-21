class CustomerModel {
  final String userId;
  final int loyaltyPoints;

  CustomerModel({
    required this.userId,
    this.loyaltyPoints = 0,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      userId: json['user_id'] as String,
      loyaltyPoints: json['loyalty_points'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'loyalty_points': loyaltyPoints,
    };
  }
}