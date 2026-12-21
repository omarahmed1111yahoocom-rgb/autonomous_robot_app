import 'package:flutter/material.dart';

import '../datasources/staff_datasource.dart';
import '../models/order_model.dart';
import 'kitchen_orders_screen.dart' show kPrimaryColor, kAccentColor, kBackgroundColor;

class OrderDetailScreen extends StatefulWidget {
  final OrderModel order;

  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _datasource = StaffDatasource();
  late String _currentStatus;
  bool _isUpdating = false;

  // The forward progression of statuses a kitchen staff member can move
  // an order through. 'cancelled' is reachable from any state separately.
  static const List<String> _statusFlow = [
    'pending',
    'confirmed',
    'preparing',
    'ready',
    'delivered',
  ];

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order.status;
  }

  String? get _nextStatus {
    final index = _statusFlow.indexOf(_currentStatus);
    if (index == -1 || index == _statusFlow.length - 1) return null;
    return _statusFlow[index + 1];
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isUpdating = true);
    try {
      await _datasource.updateOrderStatus(
        orderId: widget.order.id,
        status: status,
      );

      // When an order is marked ready, queue a delivery task for the robot
      // so it knows to bring food to this table.
      if (status == 'ready') {
        try {
          await _datasource.queueDeliveryForOrder(
            restaurantId: widget.order.restaurantId,
            tableId: widget.order.tableId,
          );
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Order marked ready, but could not queue robot delivery: $e',
                ),
              ),
            );
          }
        }
      }

      setState(() => _currentStatus = status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order marked as $status')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  String _formatLabel(String status) {
    switch (status) {
      case 'confirmed':
        return 'Confirm Order';
      case 'preparing':
        return 'Start Preparing';
      case 'ready':
        return 'Mark Ready';
      case 'delivered':
        return 'Mark Delivered';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;

    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: Text('Order · Table ${order.tableNumber}'),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Table ${order.tableNumber}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    Text(
                      'Source: ${order.source}',
                      style: const TextStyle(color: Colors.black54, fontSize: 13),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: kAccentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _currentStatus,
                    style: const TextStyle(
                      color: kAccentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Text('Items',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),

          ...order.items.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: kPrimaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${item.quantity}x',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: kPrimaryColor),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.menuItemName,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (item.specialNote != null && item.specialNote!.isNotEmpty)
                          Text(
                            item.specialNote!,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54),
                          ),
                      ],
                    ),
                  ),
                  Text('\$${(item.unitPrice * item.quantity).toStringAsFixed(2)}'),
                ],
              ),
            ),
          ),

          if (order.specialComments != null && order.specialComments!.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Special comments',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(order.specialComments!),
            ),
          ],

          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text('\$${order.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16, color: kPrimaryColor)),
            ],
          ),

          const SizedBox(height: 28),

          if (_currentStatus != 'delivered' && _currentStatus != 'cancelled') ...[
            if (_nextStatus != null)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isUpdating ? null : () => _updateStatus(_nextStatus!),
                  style: FilledButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _isUpdating
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(_formatLabel(_nextStatus!)),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isUpdating ? null : () => _updateStatus('cancelled'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Cancel Order', style: TextStyle(color: Colors.redAccent)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}