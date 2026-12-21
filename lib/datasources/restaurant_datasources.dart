import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import '../models/restaurant_model.dart';

class RestaurantDatasource {
  final SupabaseClient _client = Supabase.instance.client;

  Future<String> uploadLogo({
    required Uint8List fileBytes,
    required String fileExtension,
  }) async {
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}.$fileExtension';

    await _client.storage.from('restaurant-logos').uploadBinary(
          fileName,
          fileBytes,
        );

    final publicUrl =
        _client.storage.from('restaurant-logos').getPublicUrl(fileName);

    return publicUrl;
  }

  // Finds a robot by serial number, returns null if not found
  Future<Map<String, dynamic>?> findRobotBySerial(String serialNumber) async {
    final result = await _client
        .from('robots')
        .select()
        .eq('serial_number', serialNumber)
        .maybeSingle();

    return result;
  }

  // Checks if a robot is already linked to any restaurant
  Future<bool> isRobotAlreadyAssigned(String robotId) async {
    final result = await _client
        .from('restaurant_robots')
        .select()
        .eq('robot_id', robotId)
        .maybeSingle();

    return result != null;
  }

  Future<RestaurantModel> createRestaurant({
    required String name,
    required String address,
    required String phone,
    required String email,
    String? logoUrl,
  }) async {
    final insertMap = {
      'name': name,
      'address': address,
      'phone': phone,
      'email': email,
      'logo_url': logoUrl,
    };

    final row = await _client
        .from('restaurants')
        .insert(insertMap)
        .select()
        .single();

    return RestaurantModel.fromJson(row);
  }

  // Creates the single default floor for a restaurant, returns the floor_id
  Future<String> createDefaultFloor(String restaurantId) async {
    final floorRow = await _client
        .from('floors')
        .insert({
          'restaurant_id': restaurantId,
          'floor_number': 1,
          'floor_name': 'Ground Floor',
          'grid_rows': 10,
          'grid_cols': 14,
        })
        .select()
        .single();

    return floorRow['id'] as String;
  }

  // Links robot to restaurant + floor
  Future<void> assignRobotToRestaurant({
    required String restaurantId,
    required String robotId,
    required String floorId,
  }) async {
    await _client.from('restaurant_robots').insert({
      'restaurant_id': restaurantId,
      'robot_id': robotId,
      'floor_id': floorId,
    });
  }

// Gets all tasks for the robot assigned to a restaurant, ordered by queue order
  Future<List<Map<String, dynamic>>> getRobotTasksForRestaurant(
      String restaurantId) async {
    final robotId = await getRobotIdForRestaurant(restaurantId);

    if (robotId == null) return [];

    final result = await _client
        .from('robot_tasks')
        .select('id, task_type, status, created_at, target_table_id, tables(table_number)')
        .eq('robot_id', robotId)
        .order('created_at', ascending: true);

    return List<Map<String, dynamic>>.from(result);
  }

  // Gets the restaurant linked to a given admin user
  Future<String?> getRestaurantIdForAdmin(String userId) async {
    final result = await _client
        .from('admins')
        .select('restaurant_id')
        .eq('user_id', userId)
        .maybeSingle();

    return result?['restaurant_id'] as String?;
  }

  // Gets all tables for a restaurant, with id and table_number
  Future<List<Map<String, dynamic>>> getTablesForRestaurant(
      String restaurantId) async {
    final result = await _client
        .from('tables')
        .select('id, table_number')
        .eq('restaurant_id', restaurantId)
        .order('table_number');

    return List<Map<String, dynamic>>.from(result);
  }


  // Gets the robot assigned to a restaurant
  Future<String?> getRobotIdForRestaurant(String restaurantId) async {
    final result = await _client
        .from('restaurant_robots')
        .select('robot_id')
        .eq('restaurant_id', restaurantId)
        .maybeSingle();

    return result?['robot_id'] as String?;
  }

  // Inserts business hours - same hours for all 7 days
  Future<void> setBusinessHours({
    required String restaurantId,
    required String openTime,
    required String closeTime,
  }) async {
    final rows = List.generate(
      7,
      (dayOfWeek) => {
        'restaurant_id': restaurantId,
        'day_of_week': dayOfWeek,
        'open_time': openTime,
        'close_time': closeTime,
      },
    );

    await _client.from('business_hours').insert(rows);
  }
}