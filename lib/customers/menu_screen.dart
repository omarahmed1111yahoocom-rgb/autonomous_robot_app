import 'package:autonomous_waiter/customers/cart_scene.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cart_provider.dart';

class MenuScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  final String tableId;
  final String tableNumber;

  const MenuScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    required this.tableId,
    required this.tableNumber,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  final _client = Supabase.instance.client;
  final _cart = CartProvider();

  TabController? _tabController;
  List<Map<String, dynamic>> _categories = [];
  Map<String, List<Map<String, dynamic>>> _itemsByCategory = {};

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _cart.addListener(_onCartChanged);
    _loadMenu();
  }

  void _onCartChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cart.removeListener(_onCartChanged);
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _loadMenu() async {
    try {
      final categoriesData = await _client
          .from('menu_categories')
          .select()
          .eq('restaurant_id', widget.restaurantId)
          .eq('is_active', true)
          .order('display_order');

      final itemsData = await _client
          .from('menu_items')
          .select()
          .eq('restaurant_id', widget.restaurantId)
          .eq('is_available', true)
          .order('display_order');

      final categories = List<Map<String, dynamic>>.from(categoriesData);
      final items = List<Map<String, dynamic>>.from(itemsData);

      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final cat in categories) {
        grouped[cat['id'] as String] = items
            .where((item) => item['category_id'] == cat['id'])
            .toList();
      }

      setState(() {
        _categories = categories;
        _itemsByCategory = grouped;
        _tabController =
            TabController(length: categories.length, vsync: this);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load menu: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      appBar: AppBar(
        title: Text(widget.restaurantName),
        backgroundColor: const Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
        bottom: _tabController != null && _categories.isNotEmpty
            ? TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: _categories
                    .map((cat) => Tab(text: cat['name'] as String))
                    .toList(),
              )
            : null,
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_rounded),
                onPressed: _cart.items.isEmpty
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CartScreen(
                              cart: _cart,
                              restaurantId: widget.restaurantId,
                              restaurantName: widget.restaurantName,
                              tableId: widget.tableId,
                              tableNumber: widget.tableNumber,
                            ),
                          ),
                        );
                      },
              ),
              if (_cart.itemCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      '${_cart.itemCount}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!));
    }

    if (_categories.isEmpty) {
      return const Center(
        child: Text(
          'No menu items available yet.',
          style: TextStyle(color: Colors.black54),
        ),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: _categories.map((cat) {
        final items = _itemsByCategory[cat['id']] ?? [];
        if (items.isEmpty) {
          return const Center(
            child: Text(
              'No items in this category.',
              style: TextStyle(color: Colors.black54),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return _MenuItemCard(item: item, cart: _cart);
          },
        );
      }).toList(),
    );
  }
}

class _MenuItemCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final CartProvider cart;

  const _MenuItemCard({required this.item, required this.cart});

  @override
  Widget build(BuildContext context) {
    final itemId = item['id'] as String;
    final name = item['name'] as String;
    final description = item['description'] as String?;
    final price = (item['price'] as num).toDouble();
    final imageUrl = item['image_url'] as String?;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: imageUrl != null && imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      width: 70,
                      height: 70,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          _placeholderImage(),
                    )
                  : _placeholderImage(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF9B1C1C),
                    ),
                  ),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    '\$${price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF9B1C1C),
                    ),
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: cart,
              builder: (context, _) {
                final qty = cart.quantityOf(itemId);
                if (qty == 0) {
                  return IconButton(
                    icon: const Icon(Icons.add_circle,
                        color: Color(0xFF9B1C1C), size: 32),
                    onPressed: () => cart.addItem(
                      menuItemId: itemId,
                      name: name,
                      price: price,
                    ),
                  );
                }
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline,
                          color: Color(0xFF9B1C1C)),
                      onPressed: () => cart.removeOneOf(itemId),
                    ),
                    Text(
                      '$qty',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle,
                          color: Color(0xFF9B1C1C)),
                      onPressed: () => cart.addItem(
                        menuItemId: itemId,
                        name: name,
                        price: price,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      width: 70,
      height: 70,
      color: const Color(0xFFEBDCCB),
      child: const Icon(
        Icons.restaurant_rounded,
        color: Color(0xFF9B1C1C),
      ),
    );
  }
}