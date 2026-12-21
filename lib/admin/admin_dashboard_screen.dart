import 'package:autonomous_waiter/admin/robot_tasks.dart';
import 'package:autonomous_waiter/admin_signup/tables_qr_codes.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../create_restaurant_layout_screen.dart';
import '../login_screen.dart';
import '../datasources/restaurant_datasources.dart';
import 'admin_tools_screen.dart';
// TODO: import your EditMenuScreen when it exists:
// import '../menu/edit_menu_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const Color _brown = Color(0xFF9B1C1C);
  static const Color _lightBrown = Color(0xFF9B1C1C);
  static const Color _bg = Color(0xFFFDF6E3);

  final _restaurantDatasource = RestaurantDatasource();
  bool _isLoadingQrCodes = false;
  bool _isLoadingTasks = false;

  Future<void> _logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _viewQrCodes(BuildContext context) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _isLoadingQrCodes = true);

    try {
      final restaurantId =
          await _restaurantDatasource.getRestaurantIdForAdmin(user.id);

      if (restaurantId == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No restaurant found for this admin.')),
        );
        return;
      }

      final tables =
          await _restaurantDatasource.getTablesForRestaurant(restaurantId);

      if (!context.mounted) return;

      if (tables.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No tables found for this restaurant.')),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TableQrCodesScreen(tables: tables),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading QR codes: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingQrCodes = false);
    }
  }

  Future<void> _viewRobotTasks(BuildContext context) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    setState(() => _isLoadingTasks = true);

    try {
      final restaurantId =
          await _restaurantDatasource.getRestaurantIdForAdmin(user.id);

      if (restaurantId == null) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No restaurant found for this admin.')),
        );
        return;
      }

      if (!context.mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RobotTasksScreen(restaurantId: restaurantId),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading robot tasks: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingTasks = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name = (user?.userMetadata?['name'] as String?) ?? 'Admin';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Administration'),
        backgroundColor: _brown,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _brown.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: _brown,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome back,',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        name,
                        style: const TextStyle(
                          color: _brown,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 32),

              const Text(
                'What would you like to do?',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.black54,
                ),
              ),

              const SizedBox(height: 20),

              // ── Action Cards ─────────────────────────────────────────────
              _DashboardCard(
                icon: Icons.table_restaurant_rounded,
                title: 'Edit Layout',
                subtitle: 'Arrange tables, walls and sections on the floor plan',
                color: _brown,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CreateRestaurantLayoutScreen(),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _DashboardCard(
                icon: Icons.restaurant_menu_rounded,
                title: 'Edit Menu',
                subtitle: 'Add, update or remove dishes and categories',
                color: _lightBrown,
                onTap: () {
                  // Replace with real screen once built:
                  // Navigator.push(context, MaterialPageRoute(builder: (_) => const EditMenuScreen()));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Edit Menu coming soon!'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: _lightBrown,
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              _DashboardCard(
                icon: Icons.qr_code_2_rounded,
                title: 'View Table QR Codes',
                subtitle: 'See, print or save all QR codes for your tables',
                color: _brown,
                isLoading: _isLoadingQrCodes,
                onTap: () => _viewQrCodes(context),
              ),

              const SizedBox(height: 16),

              _DashboardCard(
                icon: Icons.list_alt_rounded,
                title: 'Robot Task Queue',
                subtitle: 'View all tasks assigned to your robot in order',
                color: _brown,
                isLoading: _isLoadingTasks,
                onTap: () => _viewRobotTasks(context),
              ),

              const SizedBox(height: 16),

              _DashboardCard(
                icon: Icons.build_rounded,
                title: 'Admin Tools',
                subtitle: 'Manage staff, orders, settings and more',
                color: const Color(0xFF9B1C1C),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminToolsScreen()),
                ),
              ),

              const SizedBox(height: 40),

              // ── Quick Stats strip (cosmetic – wire up to real data later) ─
              const _QuickStatsRow(),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable card ────────────────────────────────────────────────────────────

class _DashboardCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final bool isLoading;

  const _DashboardCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isLoading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.25), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.07),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  : Icon(Icons.arrow_forward_ios_rounded,
                      color: color, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Quick stats row (placeholder – hook to Supabase queries later) ───────────

class _QuickStatsRow extends StatelessWidget {
  const _QuickStatsRow();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Stats',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF9B1C1C),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(
              child: _StatChip(
                icon: Icons.chair_rounded,
                label: 'Tables',
                value: '–',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _StatChip(
                icon: Icons.receipt_long_rounded,
                label: 'Orders Today',
                value: '–',
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _StatChip(
                icon: Icons.restaurant_rounded,
                label: 'Menu Items',
                value: '–',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF9B1C1C).withOpacity(0.15)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: Color(0xFF9B1C1C), size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF9B1C1C),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}