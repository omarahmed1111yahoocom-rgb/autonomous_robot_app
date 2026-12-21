import 'package:autonomous_waiter/customers/customer_home_scene.dart'
    show kPrimaryColor, kBackgroundColor, kCardColor;
import 'package:autonomous_waiter/customers/datasources/customer_datasource.dart';
import 'package:autonomous_waiter/models/restaurant_model.dart';
import 'package:flutter/material.dart';

import 'Restaruantmapscreen.dart';

class ViewRestaurantsScreen extends StatefulWidget {
  const ViewRestaurantsScreen({super.key});

  @override
  State<ViewRestaurantsScreen> createState() => _ViewRestaurantsScreenState();
}

class _ViewRestaurantsScreenState extends State<ViewRestaurantsScreen> {
  final _datasource = CustomerDatasource();
  late Future<List<RestaurantModel>> _restaurantsFuture;

  @override
  void initState() {
    super.initState();
    _restaurantsFuture = _datasource.fetchRestaurants();
  }

  Future<void> _refresh() async {
    setState(() {
      _restaurantsFuture = _datasource.fetchRestaurants();
    });
    await _restaurantsFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text('Restaurants'),
        backgroundColor: Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<RestaurantModel>>(
          future: _restaurantsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Icon(
                    Icons.error_outline,
                    size: 48,
                    color: Colors.red.shade300,
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        'Could not load restaurants.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ),
                ],
              );
            }

            final restaurants = snapshot.data ?? [];

            if (restaurants.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Icon(
                    Icons.storefront_outlined,
                    size: 48,
                    color: kPrimaryColor.withOpacity(0.4),
                  ),
                  const SizedBox(height: 12),
                  const Center(
                    child: Text(
                      'No restaurants yet.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: restaurants.length,
              itemBuilder: (context, index) {
                final restaurant = restaurants[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RestaurantCard(
                    restaurant: restaurant,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            RestaurantMapScreen(restaurant: restaurant),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  final RestaurantModel restaurant;
  final VoidCallback onTap;

  const _RestaurantCard({required this.restaurant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFF9B1C1C).withOpacity(0.15)),
          boxShadow: [
            BoxShadow(
              color: Color(0xFF9B1C1C).withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: kCardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: restaurant.logoUrl != null
                  ? Image.network(
                      restaurant.logoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.restaurant_rounded,
                        color: Color(0xFF9B1C1C),
                        size: 28,
                      ),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const Center(
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      },
                    )
                  : const Icon(
                      Icons.restaurant_rounded,
                      color: Color(0xFF9B1C1C),
                      size: 28,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    restaurant.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF9B1C1C)
                      ,
                    ),
                  ),
                  if (restaurant.address != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      restaurant.address!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Color(0xFF9B1C1C),
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
