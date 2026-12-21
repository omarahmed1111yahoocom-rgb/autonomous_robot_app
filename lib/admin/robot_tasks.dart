import 'package:autonomous_waiter/datasources/restaurant_datasources.dart';
import 'package:flutter/material.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';

class RobotTasksScreen extends StatefulWidget {
  final String restaurantId;

  const RobotTasksScreen({super.key, required this.restaurantId});

  @override
  State<RobotTasksScreen> createState() => _RobotTasksScreenState();
}

class _RobotTasksScreenState extends State<RobotTasksScreen> {
  final _restaurantDatasource = RestaurantDatasource();
  List<Map<String, dynamic>> _tasks = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final tasks = await _restaurantDatasource
          .getRobotTasksForRestaurant(widget.restaurantId);
      setState(() {
        _tasks = tasks;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading tasks: $e';
        _isLoading = false;
      });
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'queued':
        return Colors.orange;
      case 'in_progress':
        return Colors.blue;
      case 'done':
        return Colors.green;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _taskIcon(String taskType) {
    switch (taskType) {
      case 'take_order':
        return Icons.receipt_long_rounded;
      case 'deliver':
        return Icons.delivery_dining_rounded;
      case 'checkout':
        return Icons.payment_rounded;
      case 'navigate':
        return Icons.navigation_rounded;
      case 'return':
        return Icons.u_turn_left_rounded;
      default:
        return Icons.smart_toy_rounded;
    }
  }

  String _formatTaskType(String taskType) {
    return taskType
        .split('_')
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      appBar: AppBar(
        title: const Text('Robot Task Queue'),
        backgroundColor: const Color(0xFF9B1C1C)
,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadTasks,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : _tasks.isEmpty
                  ? const Center(
                      child: Text(
                        'No tasks assigned to the robot yet.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadTasks,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _tasks.length,
                        itemBuilder: (context, index) {
                          final task = _tasks[index];
                          final taskType = task['task_type'] as String;
                          final status = task['status'] as String;
                          final tableData =
                              task['tables'] as Map<String, dynamic>?;
                          final tableNumber = tableData?['table_number'];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF9B1C1C)
,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Icon(_taskIcon(taskType),
                                      size: 18, color: const Color(0xFF9B1C1C)
),
                                  const SizedBox(width: 6),
                                  Text(_formatTaskType(taskType)),
                                ],
                              ),
                              subtitle: Text(
                                tableNumber != null
                                    ? 'Table $tableNumber'
                                    : 'No table assigned',
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _statusColor(status).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  status.replaceAll('_', ' '),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: _statusColor(status),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}