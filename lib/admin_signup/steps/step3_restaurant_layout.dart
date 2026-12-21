import 'package:autonomous_waiter/admin_signup/tables_qr_codes.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

enum ItemType { table, wall }

class PlacedItem {
  final String id;
  final ItemType type;
  int gridX;
  int gridY;
  final String? tableId;
  final int? seats;

  PlacedItem({
    required this.id,
    required this.type,
    required this.gridX,
    required this.gridY,
    this.tableId,
    this.seats,
  });
}

class Step3RestaurantLayout extends StatefulWidget {
  final String restaurantId;
  final List<dynamic> items;
  final VoidCallback onNext;
  final VoidCallback onBack;

  const Step3RestaurantLayout({
    super.key,
    required this.restaurantId,
    required this.items,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<Step3RestaurantLayout> createState() => _Step3RestaurantLayoutState();
}

class _Step3RestaurantLayoutState extends State<Step3RestaurantLayout> {
  static const int rows = 10;
  static const int columns = 14;
  static const double baseCellSize = 64.0;
  double _cellSize = baseCellSize;

  static const Color floorColorA = Color(0xFFF3E6D8);
  static const Color floorColorB = Color(0xFFEBDCCB);
  static const Color wallColor = Color(0xFF9B1C1C);
  static const Color tableColor = Color(0xFF8A5A3C);
  static const Color tableAccent = Color(0xFFC9A36A);
  static const Color chairColor = Color(0xFF7B2D2D);

  final GlobalKey _gridKey = GlobalKey();
  final List<PlacedItem> _items = [];
  String? _draggingItemId;
  bool _isLoading = false;

  final _client = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    // NO orientation call here — parent AdminSignupFlow handles it
    for (final it in widget.items) {
      if (it is PlacedItem) _items.add(it);
    }
  }

  @override
  void dispose() {
    // NO orientation call here — parent AdminSignupFlow handles it
    super.dispose();
  }

  Future<void> _saveAndNext() async {
    setState(() => _isLoading = true);

    try {
      final floorRow = await _client
          .from('floors')
          .insert({
        'restaurant_id': widget.restaurantId,
        'floor_number': 1,
        'floor_name': 'Ground Floor',
        'grid_rows': rows,
        'grid_cols': columns,
        'grid_layout': _items
            .map(
              (i) => {
            'id': i.id,
            'type': i.type.name,
            'x': i.gridX,
            'y': i.gridY,
            'tableId': i.tableId,
            'seats': i.seats,
          },
        )
            .toList(),
      })
          .select()
          .single();

      final floorId = floorRow['id'] as String;

      final tables = _items.where((i) => i.type == ItemType.table).toList();
      final List<Map<String, dynamic>> createdTables = [];

      for (final table in tables) {
        final tableRow = await _client
            .from('tables')
            .insert({
          'restaurant_id': widget.restaurantId,
          'floor_id': floorId,
          'table_number': table.tableId ?? 'T${_items.indexOf(table) + 1}',
          'seat_count': table.seats ?? 4,
          'grid_x': table.gridX,
          'grid_y': table.gridY,
          'status': 'available',
        })
            .select()
            .single();

        final tableId = tableRow['id'] as String;

        await _client
            .from('tables')
            .update({'qr_code': tableId}).eq('id', tableId);

        createdTables.add({
          'id': tableId,
          'table_number': tableRow['table_number'],
        });
      }

      widget.items.clear();
      widget.items.addAll(_items);

      if (!mounted) return;

      if (createdTables.isNotEmpty) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => TableQrCodesScreen(tables: createdTables),
          ),
        );
      }

      widget.onNext();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error saving layout: $e')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Point<int>? _globalToGrid(Offset globalPosition) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(globalPosition);
    final gx = (local.dx / _cellSize).floor();
    final gy = (local.dy / _cellSize).floor();
    if (gx < 0 || gx >= columns || gy < 0 || gy >= rows) return null;
    return Point(gx, gy);
  }

  bool _isCellOccupied(int x, int y, {String? ignoreId}) {
    return _items.any(
          (it) => it.gridX == x && it.gridY == y && it.id != ignoreId,
    );
  }

  void _showOccupiedSnackBar() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Cell is occupied')));
  }

  Future<void> _handlePaletteDrop({
    required ItemType type,
    required Offset globalPosition,
  }) async {
    final gridPoint = _globalToGrid(globalPosition);
    if (gridPoint == null) return;
    if (_isCellOccupied(gridPoint.x, gridPoint.y)) {
      _showOccupiedSnackBar();
      return;
    }

    if (type == ItemType.wall) {
      setState(() {
        _items.add(
          PlacedItem(
            id: UniqueKey().toString(),
            type: ItemType.wall,
            gridX: gridPoint.x,
            gridY: gridPoint.y,
          ),
        );
      });
      return;
    }

    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) {
        final idController = TextEditingController();
        final seatsController = TextEditingController(text: '4');
        return AlertDialog(
          title: const Text('Place Table'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idController,
                decoration: const InputDecoration(labelText: 'Table Number'),
              ),
              TextField(
                controller: seatsController,
                decoration: const InputDecoration(labelText: 'Seats'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(null),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop({
                'tableId': idController.text.trim().isEmpty
                    ? null
                    : idController.text.trim(),
                'seats': int.tryParse(seatsController.text) ?? 4,
              }),
              child: const Text('Place'),
            ),
          ],
        );
      },
    );

    if (result == null) return;
    setState(() {
      _items.add(
        PlacedItem(
          id: UniqueKey().toString(),
          type: ItemType.table,
          gridX: gridPoint.x,
          gridY: gridPoint.y,
          tableId: result['tableId'] as String?,
          seats: result['seats'] as int?,
        ),
      );
    });
  }

  void _handleMoveDrop({
    required PlacedItem item,
    required Offset globalPosition,
  }) {
    final gridPoint = _globalToGrid(globalPosition);
    if (gridPoint == null) return;
    if (_isCellOccupied(gridPoint.x, gridPoint.y, ignoreId: item.id)) {
      _showOccupiedSnackBar();
      return;
    }
    setState(() {
      final index = _items.indexWhere((e) => e.id == item.id);
      if (index != -1) {
        _items[index].gridX = gridPoint.x;
        _items[index].gridY = gridPoint.y;
      }
    });
  }

  List<Point<int>> _chairPositionsFor(PlacedItem table) {
    final needed = table.seats ?? 0;
    if (needed <= 0) return [];
    final occupied = <String>{};
    for (final item in _items) {
      occupied.add('${item.gridX},${item.gridY}');
    }
    final positions = <Point<int>>[];
    final candidateOffsets = [
      Point(0, -1),
      Point(1, 0),
      Point(0, 1),
      Point(-1, 0),
      Point(-1, -1),
      Point(1, -1),
      Point(-1, 1),
      Point(1, 1),
    ];
    for (final offset in candidateOffsets) {
      if (positions.length >= needed) break;
      final cx = table.gridX + offset.x;
      final cy = table.gridY + offset.y;
      if (cx < 0 || cy < 0 || cx >= columns || cy >= rows) continue;
      if (occupied.contains('$cx,$cy')) continue;
      positions.add(Point(cx, cy));
    }
    var ring = 2;
    while (positions.length < needed && ring < max(rows, columns)) {
      for (int dx = -ring; dx <= ring && positions.length < needed; dx++) {
        for (int dy = -ring; dy <= ring && positions.length < needed; dy++) {
          if (dx.abs() != ring && dy.abs() != ring) continue;
          final cx = table.gridX + dx;
          final cy = table.gridY + dy;
          if (cx < 0 || cy < 0 || cx >= columns || cy >= rows) continue;
          if (occupied.contains('$cx,$cy')) continue;
          final point = Point(cx, cy);
          if (!positions.contains(point)) positions.add(point);
        }
      }
      ring++;
    }
    return positions.take(needed).toList();
  }

  double _chairRotationFor(PlacedItem table, Point<int> chairPos) {
    final dx = chairPos.x - table.gridX;
    final dy = chairPos.y - table.gridY;
    if (dx == 0 && dy < 0) return 0;
    if (dx > 0 && dy == 0) return pi / 2;
    if (dx == 0 && dy > 0) return pi;
    if (dx < 0 && dy == 0) return -pi / 2;
    return 0;
  }

  Widget _paletteButton({required ItemType type, required String label}) {
    Widget content;
    switch (type) {
      case ItemType.table:
        content = _buildTableShape(seats: 4, label: 'T');
        break;
      case ItemType.wall:
        content = _buildWallShape();
        break;
    }
    const size = 40.0;
    return Draggable<Map<String, dynamic>>(
      data: {'type': type},
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(width: size, height: size, child: content),
      ),
      childWhenDragging: Opacity(
        opacity: 0.4,
        child: SizedBox(width: size, height: size, child: content),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: size, height: size, child: content),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 8)),
        ],
      ),
    );
  }

  Widget _buildWallShape() {
    return Container(
      decoration: BoxDecoration(
        color: wallColor,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 2, offset: Offset(1, 1)),
        ],
      ),
    );
  }

  Widget _buildTableShape({required int seats, String? label}) {
    final isRound = seats <= 4;
    final fontSize = (_cellSize * 0.22).clamp(10.0, 14.0);
    final smallFontSize = (_cellSize * 0.18).clamp(9.0, 12.0);
    return Container(
      margin: EdgeInsets.all((_cellSize * 0.05).clamp(1.0, 3.0)),
      decoration: BoxDecoration(
        color: tableColor,
        shape: isRound ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isRound ? null : BorderRadius.circular(10),
        border: Border.all(color: tableAccent, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 2)),
        ],
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label ?? '',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: fontSize,
                ),
              ),
              if (seats > 0)
                Text(
                  '$seats',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: smallFontSize,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _placedItemWidget(PlacedItem item) {
    return Positioned(
      left: item.gridX * _cellSize,
      top: item.gridY * _cellSize,
      width: _cellSize,
      height: _cellSize,
      child: Draggable<PlacedItem>(
        data: item,
        feedback: Material(
          color: Colors.transparent,
          child: _itemTile(item, isFeedback: true),
        ),
        childWhenDragging: Opacity(opacity: 0.25, child: _itemTile(item)),
        onDragStarted: () => setState(() => _draggingItemId = item.id),
        onDraggableCanceled: (_, __) =>
            setState(() => _draggingItemId = null),
        onDragEnd: (_) => setState(() => _draggingItemId = null),
        child: GestureDetector(
          onTap: () => _showDetails(item),
          child: _itemTile(item),
        ),
      ),
    );
  }

  Widget _itemTile(PlacedItem item, {bool isFeedback = false}) {
    switch (item.type) {
      case ItemType.wall:
        return _buildWallShape();
      case ItemType.table:
        final label = item.tableId != null ? 'T${item.tableId}' : 'T';
        return _buildTableShape(seats: item.seats ?? 0, label: label);
    }
  }

  Widget _chairWidget(double rotation) {
    return Center(
      child: Transform.rotate(
        angle: rotation,
        child: Container(
          width: (_cellSize * 0.6).clamp(18.0, 22.0),
          height: (_cellSize * 0.6).clamp(18.0, 22.0),
          decoration: BoxDecoration(
            color: chairColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 2,
                offset: Offset(1, 1),
              ),
            ],
          ),
          child: Icon(
            Icons.event_seat,
            size: (_cellSize * 0.4).clamp(12.0, 14.0),
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _showDetails(PlacedItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          item.type == ItemType.table ? 'Table Details' : 'Wall Details',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Grid: (${item.gridX}, ${item.gridY})'),
            if (item.type == ItemType.table) ...[
              Text('Table ID: ${item.tableId ?? '-'}'),
              Text('Seats: ${item.seats ?? 0}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              setState(() => _items.removeWhere((e) => e.id == item.id));
              Navigator.of(context).pop();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFE3D6),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.maxWidth - 70;
            final isNarrow = availableWidth < columns * baseCellSize;
            _cellSize = isNarrow
                ? (availableWidth / columns).clamp(36.0, baseCellSize)
                : baseCellSize;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 70,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Tools',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                          color: Color(0xFF9B1C1C),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _paletteButton(
                                type: ItemType.table,
                                label: 'Table',
                              ),
                              const SizedBox(height: 6),
                              _paletteButton(
                                type: ItemType.wall,
                                label: 'Wall',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _isLoading ? null : widget.onBack,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            side: const BorderSide(color: Color(0xFF5B3A29)),
                          ),
                          child: const Text(
                            'Back',
                            style: TextStyle(
                              color: Color(0xFF9B1C1C),
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _isLoading ? null : _saveAndNext,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF9B1C1C),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                              : const Text(
                            'Next',
                            style: TextStyle(fontSize: 9),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        child: DragTarget<Object>(
                          onWillAcceptWithDetails: (details) => true,
                          onAcceptWithDetails: (details) {
                            final data = details.data;
                            if (data is Map && data.containsKey('type')) {
                              final typeValue = data['type'];
                              if (typeValue is ItemType) {
                                _handlePaletteDrop(
                                  type: typeValue,
                                  globalPosition: details.offset,
                                );
                                return;
                              }
                            }
                            if (data is PlacedItem) {
                              _handleMoveDrop(
                                item: data,
                                globalPosition: details.offset,
                              );
                            }
                          },
                          builder: (context, candidate, rejected) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                key: _gridKey,
                                width: columns * _cellSize,
                                height: rows * _cellSize,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: wallColor,
                                    width: 2,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    CustomPaint(
                                      size: Size(
                                        columns * _cellSize,
                                        rows * _cellSize,
                                      ),
                                      painter: _FloorPainter(
                                        rows: rows,
                                        columns: columns,
                                        cellSize: _cellSize,
                                        colorA: floorColorA,
                                        colorB: floorColorB,
                                      ),
                                    ),
                                    for (final item in _items.where(
                                          (i) => i.type == ItemType.table,
                                    ))
                                      for (final p
                                      in _chairPositionsFor(item))
                                        Positioned(
                                          left: p.x * _cellSize,
                                          top: p.y * _cellSize,
                                          width: _cellSize,
                                          height: _cellSize,
                                          child: _chairWidget(
                                            _chairRotationFor(item, p),
                                          ),
                                        ),
                                    for (final item in _items)
                                      _placedItemWidget(item),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FloorPainter extends CustomPainter {
  final int rows;
  final int columns;
  final double cellSize;
  final Color colorA;
  final Color colorB;

  _FloorPainter({
    required this.rows,
    required this.columns,
    required this.cellSize,
    required this.colorA,
    required this.colorB,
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