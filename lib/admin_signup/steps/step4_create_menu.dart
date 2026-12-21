import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Step4CreateMenu extends StatefulWidget {
  final String restaurantId;
  final List<dynamic> menuItems;
  final VoidCallback onFinish;
  final VoidCallback onBack;

  const Step4CreateMenu({
    super.key,
    required this.restaurantId,
    required this.menuItems,
    required this.onFinish,
    required this.onBack,
  });

  @override
  State<Step4CreateMenu> createState() => _Step4CreateMenuState();
}

class _LocalMenuItem {
  final String id;
  String name;
  String category;
  String price;
  String description;

  _LocalMenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.description,
  });
}

class _Step4CreateMenuState extends State<Step4CreateMenu> {
  final List<_LocalMenuItem> _items = [];
  final List<String> _categories = [];
  final _categoryController = TextEditingController();
  final _client = Supabase.instance.client;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  void _addCategory() {
    final name = _categoryController.text.trim();
    if (name.isEmpty || _categories.contains(name)) return;
    setState(() => _categories.add(name));
    _categoryController.clear();
  }

  void _deleteItem(String id) {
    setState(() => _items.removeWhere((i) => i.id == id));
  }

  Future<void> _addItem() async {
    if (_categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one category first')),
      );
      return;
    }

    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String selectedCategory = _categories.first;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Add Menu Item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Item Name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setStateDialog(() => selectedCategory = v!),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Description'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (result != true || nameCtrl.text.trim().isEmpty) return;

    setState(() {
      _items.add(
        _LocalMenuItem(
          id: UniqueKey().toString(),
          name: nameCtrl.text.trim(),
          category: selectedCategory,
          price: priceCtrl.text.trim(),
          description: descCtrl.text.trim(),
        ),
      );
    });
  }

  Future<void> _saveAndFinish() async {
    setState(() => _isLoading = true);

    try {
      // 1. Insert categories and get their IDs
      final Map<String, String> categoryIds = {};

      for (int i = 0; i < _categories.length; i++) {
        final catRow = await _client
            .from('menu_categories')
            .insert({
              'restaurant_id': widget.restaurantId,
              'name': _categories[i],
              'display_order': i,
              'is_active': true,
            })
            .select()
            .single();
        categoryIds[_categories[i]] = catRow['id'] as String;
      }

      // 2. Insert menu items
      for (int i = 0; i < _items.length; i++) {
        final item = _items[i];
        final categoryId = categoryIds[item.category];
        if (categoryId == null) continue;

        await _client.from('menu_items').insert({
          'restaurant_id': widget.restaurantId,
          'category_id': categoryId,
          'name': item.name,
          'description': item.description,
          'price': double.tryParse(item.price) ?? 0.0,
          'is_available': true,
          'display_order': i,
        });
      }

      widget.onFinish();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error saving menu: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    // Restore all orientations when leaving this screen
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<_LocalMenuItem>>{};
    for (final cat in _categories) {
      grouped[cat] = _items.where((i) => i.category == cat).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create Your Menu',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF9B1C1C),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add categories first, then add items inside them.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _categoryController,
                        decoration: const InputDecoration(
                          labelText: 'New Category',
                          border: OutlineInputBorder(),
                          hintText: 'e.g. Starters, Mains, Drinks',
                        ),
                        onSubmitted: (_) => _addCategory(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _addCategory,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF9B1C1C),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                      ),
                      child: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                if (_categories.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    children: _categories
                        .map(
                          (c) => Chip(
                            label: Text(c),
                            backgroundColor: const Color(0xFFEBDCCB),
                            deleteIcon: const Icon(Icons.close, size: 16),
                            onDeleted: () =>
                                setState(() => _categories.remove(c)),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 20),
                ],

                if (_items.isEmpty && _categories.isNotEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No items yet. Tap + Add Item.',
                        style: TextStyle(color: Colors.black45),
                      ),
                    ),
                  ),

                for (final cat in _categories)
                  if (grouped[cat]!.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Text(
                        cat,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF9B1C1C),
                        ),
                      ),
                    ),
                    ...grouped[cat]!.map(
                      (item) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBDCCB),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.restaurant_menu_rounded,
                              color: Color(0xFF9B1C1C),
                            ),
                          ),
                          title: Text(item.name),
                          subtitle: item.description.isNotEmpty
                              ? Text(
                                  item.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.price.isNotEmpty ? '\$${item.price}' : '',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF9B1C1C),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () => _deleteItem(item.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFD9C4B0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : widget.onBack,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Color(0xFF9B1C1C)),
                  ),
                  child: const Text(
                    'Back',
                    style: TextStyle(color: Color(0xFF9B1C1C)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _addItem,
                  icon: const Icon(Icons.add, color: Color(0xFF9B1C1C)),
                  label: const Text(
                    'Add Item',
                    style: TextStyle(color: Color(0xFF9B1C1C)),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: Color(0xFF9B1C1C)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: _isLoading ? null : _saveAndFinish,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF9B1C1C),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Finish & Register'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
