import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:autonomous_waiter/models/restaurant_model.dart';
import 'package:autonomous_waiter/customers/models/menu_models.dart';
import 'package:autonomous_waiter/customers/models/restaurant_table_model.dart';

class CustomerDatasource {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<RestaurantModel>> fetchRestaurants() async {
    final rows = await _client
        .from('restaurants')
        .select()
        .order('name', ascending: true);

    return List<Map<String, dynamic>>.from(
      rows,
    ).map(RestaurantModel.fromJson).toList();
  }

  Future<FloorLayoutModel?> fetchFloorLayout(String restaurantId) async {
    final row = await _client
        .from('floors')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('floor_number', ascending: true)
        .limit(1)
        .single();

    return FloorLayoutModel.fromJson(Map<String, dynamic>.from(row));
  }

  Future<List<RestaurantTableModel>> fetchTables(String restaurantId) async {
    final rows = await _client
        .from('tables')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('table_number', ascending: true);

    return List<Map<String, dynamic>>.from(
      rows,
    ).map(RestaurantTableModel.fromJson).toList();
  }

  Future<List<MenuCategoryModel>> fetchMenuCategories(
    String restaurantId,
  ) async {
    final rows = await _client
        .from('menu_categories')
        .select()
        .eq('restaurant_id', restaurantId)
        .eq('is_active', true)
        .order('display_order', ascending: true);

    return List<Map<String, dynamic>>.from(
      rows,
    ).map(MenuCategoryModel.fromJson).toList();
  }

  Future<List<MenuItemModel>> fetchMenuItems(String restaurantId) async {
    final rows = await _client
        .from('menu_items')
        .select()
        .eq('restaurant_id', restaurantId)
        .eq('is_available', true)
        .order('display_order', ascending: true);

    return List<Map<String, dynamic>>.from(
      rows,
    ).map(MenuItemModel.fromJson).toList();
  }

  /// Places an order and returns the new order's ID so the caller can
  /// navigate to the order tracking screen.
  Future<String> placeOrder({
    required String restaurantId,
    required String tableId,
    required Map<MenuItemModel, int> cartItems,
    String? specialComments,
  }) async {
    final orderRow = await _client
        .from('orders')
        .insert({
          'restaurant_id': restaurantId,
          'table_id': tableId,
          'customer_id': null,
          'status': 'pending',
          'special_comments': specialComments,
          'source': 'app',
        })
        .select()
        .single();

    final orderId = orderRow['id'] as String;

    for (final entry in cartItems.entries) {
      final item = entry.key;
      final quantity = entry.value;
      await _client.from('order_items').insert({
        'order_id': orderId,
        'menu_item_id': item.id,
        'quantity': quantity,
        'unit_price': item.price,
      });
    }

    return orderId;
  }

  /// Fetches the current status of a single order. Used by the tracking
  /// screen to poll for updates.
  Future<String> fetchOrderStatus(String orderId) async {
    final row = await _client
        .from('orders')
        .select('status')
        .eq('id', orderId)
        .single();

    return row['status'] as String;
  }

  Future<void> createReservation({
    required String restaurantId,
    required String tableId,
    required String floorId,
    required int partySize,
    required DateTime reservedAt,
  }) async {
    await _client.from('reservations').insert({
      'restaurant_id': restaurantId,
      'table_id': tableId,
      'floor_id': floorId,
      'party_size': partySize,
      'reserved_at': reservedAt.toIso8601String(),
      'status': 'pending',
    });
  }
}
