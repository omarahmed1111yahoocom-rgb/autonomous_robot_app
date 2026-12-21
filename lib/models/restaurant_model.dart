class RestaurantModel {
  final String id;
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final double? gpsLat;
  final double? gpsLng;
  final String? logoUrl;
  final DateTime createdAt;

  RestaurantModel({
    required this.id,
    required this.name,
    this.address,
    this.phone,
    this.email,
    this.gpsLat,
    this.gpsLng,
    this.logoUrl,
    required this.createdAt,
  });

  factory RestaurantModel.fromJson(Map<String, dynamic> json) {
    return RestaurantModel(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      gpsLat: (json['gps_lat'] as num?)?.toDouble(),
      gpsLng: (json['gps_lng'] as num?)?.toDouble(),
      logoUrl: json['logo_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'phone': phone,
      'email': email,
      'gps_lat': gpsLat,
      'gps_lng': gpsLng,
      'logo_url': logoUrl,
    };
  }
}