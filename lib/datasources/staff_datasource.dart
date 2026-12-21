import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order_model.dart';
import '../models/reservation_model.dart';
import '../datasources/auth_datasource.dart';

class StaffDatasource {
  final SupabaseClient _client = Supabase.instance.client;
  final AuthDatasource _authDatasource = AuthDatasource();

  Future<String> fetchAdminRestaurantId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Not logged in.');

    final row = await _client
        .from('admins')
        .select('restaurant_id')
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) {
      throw Exception(
        'No admin record found for user $userId. '
        'Make sure this account exists in the admins table.',
      );
    }

    return row['restaurant_id'] as String;
  }

  Future<String> fetchKitchenStaffRestaurantId() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw Exception('Not logged in.');

    final row = await _client
        .from('kitchen_staff')
        .select('restaurant_id')
        .eq('user_id', userId)
        .maybeSingle();

    if (row == null) {
      throw Exception(
        'No kitchen staff record found for user $userId.',
      );
    }

    return row['restaurant_id'] as String;
  }

  Future<List<OrderModel>> fetchOrders(String restaurantId) async {
    final rows = await _client
        .from('orders')
        .select('*, tables(table_number), order_items(*, menu_items(name))')
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((row) => OrderModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    await _client.from('orders').update({
      'status': status,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', orderId);
  }

  // Creates a 'deliver' robot task when an order is confirmed, so the
  // robot knows to bring the food to this table once it's ready.
  Future<void> queueDeliveryForOrder({
    required String restaurantId,
    required String tableId,
  }) async {
    final restaurantRobot = await _client
        .from('restaurant_robots')
        .select('robot_id')
        .eq('restaurant_id', restaurantId)
        .maybeSingle();

    if (restaurantRobot == null) {
      throw Exception('No robot assigned to this restaurant.');
    }

    final robotId = restaurantRobot['robot_id'] as String;

    await _client.from('robot_tasks').insert({
      'robot_id': robotId,
      'task_type': 'deliver',
      'target_table_id': tableId,
      'status': 'queued',
    });
  }

  Future<List<ReservationModel>> fetchReservations(String restaurantId) async {
    final rows = await _client
        .from('reservations')
        .select('*, tables(table_number)')
        .eq('restaurant_id', restaurantId)
        .order('reserved_at', ascending: true);

    return (rows as List)
        .map((row) => ReservationModel.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  Future<void> createKitchenStaffAccount({
    required String name,
    required String email,
    required String password,
    required String restaurantId,
    String? station,
  }) async {
    await _authDatasource.signUpKitchenStaff(
      name: name,
      email: email,
      password: password,
      restaurantId: restaurantId,
      station: station,
    );
  }
}