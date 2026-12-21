import 'package:autonomous_waiter/customers/customer_home_scene.dart'
    show kBackgroundColor, kCardColor;
import 'package:autonomous_waiter/customers/datasources/customer_datasource.dart';
import 'package:autonomous_waiter/customers/order_tracking_screen.dart';
import 'package:autonomous_waiter/models/restaurant_model.dart';
import 'package:flutter/material.dart';

import '../models/menu_models.dart';

class MenuScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  const MenuScreen({super.key, required this.restaurant});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _datasource = CustomerDatasource();
  late Future<_MenuData> _menuFuture;

  // Cart: maps a menu item to the quantity selected.
  final Map<MenuItemModel, int> _cart = {};

  @override
  void initState() {
    super.initState();
    _menuFuture = _loadMenu();
  }

  Future<_MenuData> _loadMenu() async {
    final categories = await _datasource.fetchMenuCategories(
      widget.restaurant.id,
    );
    final items = await _datasource.fetchMenuItems(widget.restaurant.id);
    return _MenuData(categories: categories, items: items);
  }

  void _changeQuantity(MenuItemModel item, int delta) {
    setState(() {
      final current = _cart[item] ?? 0;
      final updated = current + delta;
      if (updated <= 0) {
        _cart.remove(item);
      } else {
        _cart[item] = updated;
      }
    });
  }

  double get _cartTotal {
    double total = 0;
    _cart.forEach((item, qty) => total += item.price * qty);
    return total;
  }

  int get _cartCount => _cart.values.fold(0, (sum, qty) => sum + qty);

  void _openCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CartSheet(
        restaurant: widget.restaurant,
        cart: _cart,
        total: _cartTotal,
        datasource: _datasource,
        onCartCleared: () => setState(() => _cart.clear()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: Text('${widget.restaurant.name} Menu'),
        backgroundColor: Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<_MenuData>(
        future: _menuFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not load menu.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54),
                ),
              ),
            );
          }

          final data = snapshot.data;
          final categories = data?.categories ?? [];
          final items = data?.items ?? [];

          if (categories.isEmpty || items.isEmpty) {
            return const Center(
              child: Text(
                'No menu items available yet.',
                style: TextStyle(color: Colors.black54),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: categories.length,
            itemBuilder: (context, catIndex) {
              final category = categories[catIndex];
              final categoryItems = items
                  .where((i) => i.categoryId == category.id)
                  .toList();

              if (categoryItems.isEmpty) return const SizedBox.shrink();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 8),
                    child: Text(
                      category.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF9B1C1C),
                      ),
                    ),
                  ),
                  ...categoryItems.map(
                    (item) => _MenuItemCard(
                      item: item,
                      quantity: _cart[item] ?? 0,
                      onIncrement: () => _changeQuantity(item, 1),
                      onDecrement: () => _changeQuantity(item, -1),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              );
            },
          );
        },
      ),
      floatingActionButton: _cartCount > 0
          ? FloatingActionButton.extended(
              onPressed: _openCart,
              backgroundColor: Color(0xFF9B1C1C),
              icon: const Icon(Icons.shopping_cart_rounded),
              label: Text(
                '$_cartCount item${_cartCount > 1 ? 's' : ''} · \$${_cartTotal.toStringAsFixed(2)}',
              ),
            )
          : null,
    );
  }
}

class _MenuData {
  final List<MenuCategoryModel> categories;
  final List<MenuItemModel> items;

  _MenuData({required this.categories, required this.items});
}

class _MenuItemCard extends StatelessWidget {
  final MenuItemModel item;
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _MenuItemCard({
    required this.item,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Color(0xFF9B1C1C).withOpacity(0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: kCardColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.restaurant_rounded, color: Color(0xFF9B1C1C)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                if (item.description != null &&
                    item.description!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '\$${item.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF9B1C1C),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          quantity == 0
              ? OutlinedButton(
                  onPressed: onIncrement,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF9B1C1C)),
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(10),
                  ),
                  child: const Icon(Icons.add, color: Color(0xFF9B1C1C), size: 18),
                )
              : Row(
                  children: [
                    IconButton(
                      onPressed: onDecrement,
                      icon: const Icon(
                        Icons.remove_circle,
                        color: Color(0xFF9B1C1C),
                      ),
                    ),
                    Text(
                      '$quantity',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: onIncrement,
                      icon: const Icon(Icons.add_circle, color: Color(0xFF9B1C1C)),
                    ),
                  ],
                ),
        ],
      ),
    );
  }
}

class _CartSheet extends StatefulWidget {
  final RestaurantModel restaurant;
  final Map<MenuItemModel, int> cart;
  final double total;
  final CustomerDatasource datasource;
  final VoidCallback onCartCleared;

  const _CartSheet({
    required this.restaurant,
    required this.cart,
    required this.total,
    required this.datasource,
    required this.onCartCleared,
  });

  @override
  State<_CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<_CartSheet> {
  final _tableNumberController = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  @override
  void dispose() {
    _tableNumberController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (_tableNumberController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your table number.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      // Look up the table id from its number for this restaurant.
      final tables = await widget.datasource.fetchTables(widget.restaurant.id);
      final match = tables.where(
        (t) =>
            t.tableNumber.toLowerCase() ==
            _tableNumberController.text.trim().toLowerCase(),
      );

      if (match.isEmpty) {
        setState(() {
          _error = 'No table found with that number.';
          _isSubmitting = false;
        });
        return;
      }

      final orderId = await widget.datasource.placeOrder(
        restaurantId: widget.restaurant.id,
        tableId: match.first.id,
        cartItems: widget.cart,
      );

      if (!mounted) return;
      widget.onCartCleared();
      // Close the cart bottom sheet first, then navigate to tracking.
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(
            orderId: orderId,
            restaurantName: widget.restaurant.name,
            tableNumber: match.first.tableNumber,
            orderTotal: widget.cart.entries.fold(
              0.0,
              (sum, entry) => sum + entry.key.price * entry.value,
            ),
          ),
        ),
      );
    } catch (e) {
      setState(() => _error = 'Could not place order: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your Order',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF9B1C1C),
            ),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.3,
            ),
            child: ListView(
              shrinkWrap: true,
              children: widget.cart.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text('${entry.value}x ${entry.key.name}'),
                      ),
                      Text(
                        '\$${(entry.key.price * entry.value).toStringAsFixed(2)}',
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                '\$${widget.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF9B1C1C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _tableNumberController,
            decoration: const InputDecoration(
              labelText: 'Your table number',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _isSubmitting ? null : _placeOrder,
              style: FilledButton.styleFrom(
                backgroundColor: Color(0xFF9B1C1C),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Place Order'),
            ),
          ),
        ],
      ),
    );
  }
}
