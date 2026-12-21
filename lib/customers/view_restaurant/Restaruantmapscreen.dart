import 'dart:math';

import 'package:autonomous_waiter/customers/customer_home_scene.dart'
    show kBackgroundColor;
import 'package:autonomous_waiter/customers/datasources/customer_datasource.dart';
import 'package:autonomous_waiter/models/restaurant_model.dart';
import 'package:flutter/material.dart';

import '../models/restaurant_table_model.dart';
import 'menus_screen.dart';

/// Shows the restaurant's table layout like a map (Uber/InDrive style),
/// using the same grid coordinates the admin placed tables and walls at.
/// Tapping a table lets the customer reserve it; two bottom buttons let
/// them jump to the menu or focus on reservations.
class RestaurantMapScreen extends StatefulWidget {
  final RestaurantModel restaurant;

  const RestaurantMapScreen({super.key, required this.restaurant});

  @override
  State<RestaurantMapScreen> createState() => _RestaurantMapScreenState();
}

class _RestaurantMapScreenState extends State<RestaurantMapScreen> {
  final _datasource = CustomerDatasource();

  static const Color wallColor = Color(0xFF9B1C1C);
  static const Color tableAvailableColor = Color(0xFF8A5A3C);
  static const Color tableOccupiedColor = Color(0xFF9E9E9E);
  static const Color tableReservedColor = Color(0xFFB08968);
  static const Color tableAccent = Color(0xFFC9A36A);
  static const double cellSize = 56.0;

  late Future<_LayoutData> _layoutFuture;

  @override
  void initState() {
    super.initState();
    _layoutFuture = _loadLayout();
  }

  Future<_LayoutData> _loadLayout() async {
    final layout = await _datasource.fetchFloorLayout(widget.restaurant.id);
    final tables = await _datasource.fetchTables(widget.restaurant.id);
    return _LayoutData(layout: layout, tables: tables);
  }

  Future<void> _refresh() async {
    setState(() {
      _layoutFuture = _loadLayout();
    });
    await _layoutFuture;
  }

  void _openReserveDialog(RestaurantTableModel table) {
    showDialog(
      context: context,
      builder: (context) => _ReservationDialog(
        restaurant: widget.restaurant,
        table: table,
        datasource: _datasource,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: Row(
          children: [
            if (widget.restaurant.logoUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.restaurant.logoUrl!,
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox(width: 32, height: 32),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                widget.restaurant.name,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                'Pinch to zoom and drag to explore the restaurant layout. Tap an available table to reserve.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54, fontSize: 14),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: FutureBuilder<_LayoutData>(
                  future: _layoutFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return ListView(
                        children: [
                          const SizedBox(height: 100),
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Text(
                                'Could not load layout.\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                          ),
                        ],
                      );
                    }

                    final data = snapshot.data;
                    final layout = data?.layout;
                    final tables = data?.tables ?? [];

                    if (layout == null) {
                      return ListView(
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: Text(
                              'This restaurant hasn\'t set up its layout yet.',
                              style: TextStyle(color: Colors.black54),
                            ),
                          ),
                        ],
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final layoutWidth = layout.gridCols * cellSize;
                        final layoutHeight = layout.gridRows * cellSize;
                        final scale = min(
                          constraints.maxWidth / (layoutWidth + 32),
                          (constraints.maxHeight - 120) / (layoutHeight + 32),
                        ).clamp(0.35, 1.0);

                        return InteractiveViewer(
                          constrained: false,
                          minScale: 0.35,
                          maxScale: 3.0,
                          boundaryMargin: const EdgeInsets.all(120),
                          child: Center(
                            child: Transform.scale(
                              scale: scale,
                              alignment: Alignment.topCenter,
                              child: Container(
                                margin: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: wallColor,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: wallColor.withOpacity(0.15),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: SizedBox(
                                    width: layoutWidth,
                                    height: layoutHeight,
                                    child: Stack(
                                      children: [
                                        CustomPaint(
                                          size: Size(
                                            layout.gridCols * cellSize,
                                            layout.gridRows * cellSize,
                                          ),
                                          painter: _FloorPainter(
                                            rows: layout.gridRows,
                                            columns: layout.gridCols,
                                            cellSize: cellSize,
                                          ),
                                        ),
                                        for (final wall in layout.walls)
                                          Positioned(
                                            left: wall.gridX * cellSize,
                                            top: wall.gridY * cellSize,
                                            width: cellSize,
                                            height: cellSize,
                                            child: Container(
                                              margin: const EdgeInsets.all(1),
                                              decoration: BoxDecoration(
                                                color: wallColor,
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                            ),
                                          ),
                                        for (final table in tables)
                                          Positioned(
                                            left: table.gridX * cellSize,
                                            top: table.gridY * cellSize,
                                            width: cellSize,
                                            height: cellSize,
                                            child: _TableMarker(
                                              table: table,
                                              cellSize: cellSize,
                                              onTap: table.status == 'available'
                                                  ? () => _openReserveDialog(
                                                      table,
                                                    )
                                                  : () => _showUnavailableSnack(
                                                      table,
                                                    ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            _BottomActionBar(restaurant: widget.restaurant),
          ],
        ),
      ),
    );
  }

  void _showUnavailableSnack(RestaurantTableModel table) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Table ${table.tableNumber} is currently ${table.status}.',
        ),
      ),
    );
  }
}

class _LayoutData {
  final FloorLayoutModel? layout;
  final List<RestaurantTableModel> tables;

  _LayoutData({required this.layout, required this.tables});
}

class _TableMarker extends StatelessWidget {
  final RestaurantTableModel table;
  final double cellSize;
  final VoidCallback onTap;

  const _TableMarker({
    required this.table,
    required this.cellSize,
    required this.onTap,
  });

  Color get _color {
    switch (table.status) {
      case 'occupied':
        return _RestaurantMapScreenState.tableOccupiedColor;
      case 'reserved':
        return _RestaurantMapScreenState.tableReservedColor;
      default:
        return _RestaurantMapScreenState.tableAvailableColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRound = table.seatCount <= 4;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: _color,
          shape: isRound ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: isRound ? null : BorderRadius.circular(10),
          border: Border.all(
            color: _RestaurantMapScreenState.tableAccent,
            width: 2.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 3,
              offset: Offset(1, 1),
            ),
          ],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  table.tableNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '${table.seatCount} seats',
                  style: const TextStyle(color: Colors.white70, fontSize: 9),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloorPainter extends CustomPainter {
  final int rows;
  final int columns;
  final double cellSize;

  static const Color colorA = Color(0xFFF3E6D8);
  static const Color colorB = Color(0xFFEBDCCB);

  _FloorPainter({
    required this.rows,
    required this.columns,
    required this.cellSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintA = Paint()..color = colorA;
    final paintB = Paint()..color = colorB;
    final gridPaint = Paint()
      ..color = Colors.black.withOpacity(0.05)
      ..strokeWidth = 1;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < columns; c++) {
        final isAlt = (r + c) % 2 == 0;
        final rect = Rect.fromLTWH(
          c * cellSize,
          r * cellSize,
          cellSize,
          cellSize,
        );
        canvas.drawRect(rect, isAlt ? paintA : paintB);
      }
    }
    for (int r = 0; r <= rows; r++) {
      final y = r * cellSize;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (int c = 0; c <= columns; c++) {
      final x = c * cellSize;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomActionBar extends StatelessWidget {
  final RestaurantModel restaurant;

  const _BottomActionBar({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0xFF9B1C1C).withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MenuScreen(restaurant: restaurant),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Color(0xFF9B1C1C)),
                ),
                icon: const Icon(
                  Icons.restaurant_menu_rounded,
                  color: Color(0xFF9B1C1C),
                ),
                label: const Text(
                  'View Menu',
                  style: TextStyle(color: Color(0xFF9B1C1C)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Tap an available table on the map to reserve it.',
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Color(0xFF9B1C1C),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.event_seat_rounded),
                label: const Text('Reservation'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReservationDialog extends StatefulWidget {
  final RestaurantModel restaurant;
  final RestaurantTableModel table;
  final CustomerDatasource datasource;

  const _ReservationDialog({
    required this.restaurant,
    required this.table,
    required this.datasource,
  });

  @override
  State<_ReservationDialog> createState() => _ReservationDialogState();
}

class _ReservationDialogState extends State<_ReservationDialog> {
  int _partySize = 2;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isSubmitting = false;
  String? _error;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _confirm() async {
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    final reservedAt = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    try {
      await widget.datasource.createReservation(
        restaurantId: widget.restaurant.id,
        tableId: widget.table.id,
        floorId: widget.table.floorId,
        partySize: _partySize,
        reservedAt: reservedAt,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Table ${widget.table.tableNumber} reserved!')),
      );
    } catch (e) {
      setState(() => _error = 'Could not reserve: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Table ${widget.table.tableNumber}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Seats: ${widget.table.seatCount}'),
          const SizedBox(height: 16),

          const Text(
            'Party size',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _partySize > 1
                    ? () => setState(() => _partySize--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$_partySize', style: const TextStyle(fontSize: 16)),
              IconButton(
                onPressed: _partySize < widget.table.seatCount
                    ? () => setState(() => _partySize++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),

          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(
              '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
            ),
            onTap: _pickDate,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.access_time_rounded),
            title: Text(_selectedTime.format(context)),
            onTap: _pickTime,
          ),

          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _confirm,
          style: FilledButton.styleFrom(backgroundColor: Color(0xFF9B1C1C)),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Reserve'),
        ),
      ],
    );
  }
}
