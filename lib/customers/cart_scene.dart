import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cart_provider.dart';
import 'order_tracking_screen.dart';

class CartScreen extends StatefulWidget {
  final CartProvider cart;
  final String restaurantId;
  final String restaurantName;
  final String tableId;
  final String tableNumber;

  const CartScreen({
    super.key,
    required this.cart,
    required this.restaurantId,
    required this.restaurantName,
    required this.tableId,
    required this.tableNumber,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _client = Supabase.instance.client;
  final _notesController = TextEditingController();
  bool _isPlacingOrder = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (widget.cart.items.isEmpty) return;

    setState(() => _isPlacingOrder = true);

    try {
      // 1. Create the order
      final orderRow = await _client
          .from('orders')
          .insert({
            'restaurant_id': widget.restaurantId,
            'table_id': widget.tableId,
            'customer_id': null, // anonymous session-based customer
            'status': 'pending',
            'special_comments': _notesController.text.trim(),
            'source': 'app',
          })
          .select()
          .single();

      final orderId = orderRow['id'] as String;

      // 2. Insert order items
      for (final item in widget.cart.items) {
        await _client.from('order_items').insert({
          'order_id': orderId,
          'menu_item_id': item.menuItemId,
          'quantity': item.quantity,
          'unit_price': item.price,
        });
      }

      final total = widget.cart.totalPrice;
      widget.cart.clear();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(
            orderId: orderId,
            restaurantName: widget.restaurantName,
            tableNumber: widget.tableNumber,
            orderTotal: total,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error placing order: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      appBar: AppBar(
        title: const Text('Your Cart'),
        backgroundColor: const Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: ListenableBuilder(
        listenable: widget.cart,
        builder: (context, _) {
          if (widget.cart.items.isEmpty) {
            return const Center(
              child: Text(
                'Your cart is empty.',
                style: TextStyle(color: Colors.black54),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.cart.items.length,
                  itemBuilder: (context, index) {
                    final item = widget.cart.items[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(item.name),
                        subtitle: Text(
                            '\$${item.price.toStringAsFixed(2)} x ${item.quantity}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: Color(0xFF9B1C1C)),
                              onPressed: () =>
                                  widget.cart.removeOneOf(item.menuItemId),
                            ),
                            Text('${item.quantity}'),
                            IconButton(
                              icon: const Icon(Icons.add_circle,
                                  color: Color(0xFF9B1C1C)),
                              onPressed: () => widget.cart.addItem(
                                menuItemId: item.menuItemId,
                                name: item.name,
                                price: item.price,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    labelText: 'Special instructions (optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFD9C4B0))),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '\$${widget.cart.totalPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF9B1C1C),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isPlacingOrder ? null : _placeOrder,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF9B1C1C),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isPlacingOrder
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Place Order'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}