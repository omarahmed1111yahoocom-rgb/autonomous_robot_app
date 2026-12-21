class FloorWall {
  final int gridX;
  final int gridY;

  FloorWall({required this.gridX, required this.gridY});

  factory FloorWall.fromJson(Map<String, dynamic> json) {
    return FloorWall(
      gridX: (json['x'] as num).toInt(),
      gridY: (json['y'] as num).toInt(),
    );
  }
}

class FloorLayoutModel {
  final int gridRows;
  final int gridCols;
  final List<FloorWall> walls;

  FloorLayoutModel({
    required this.gridRows,
    required this.gridCols,
    required this.walls,
  });

  factory FloorLayoutModel.fromJson(Map<String, dynamic> json) {
    final layout = json['grid_layout'];
    final walls = <FloorWall>[];

    if (layout is List) {
      for (final item in layout) {
        if (item is Map<String, dynamic> && item['type'] == 'wall') {
          walls.add(FloorWall.fromJson(item));
        }
      }
    }

    return FloorLayoutModel(
      gridRows: (json['grid_rows'] as num).toInt(),
      gridCols: (json['grid_cols'] as num).toInt(),
      walls: walls,
    );
  }
}

class RestaurantTableModel {
  final String id;
  final String tableNumber;
  final int seatCount;
  final int gridX;
  final int gridY;
  final String status;
  final String floorId;

  RestaurantTableModel({
    required this.id,
    required this.tableNumber,
    required this.seatCount,
    required this.gridX,
    required this.gridY,
    required this.status,
    required this.floorId,
  });

  factory RestaurantTableModel.fromJson(Map<String, dynamic> json) {
    return RestaurantTableModel(
      id: json['id'] as String,
      tableNumber: json['table_number'] as String,
      seatCount: (json['seat_count'] as num).toInt(),
      gridX: (json['grid_x'] as num).toInt(),
      gridY: (json['grid_y'] as num).toInt(),
      status: json['status'] as String? ?? 'available',
      floorId: json['floor_id'] as String? ?? '',
    );
  }
}
