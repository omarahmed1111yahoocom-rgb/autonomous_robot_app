import 'package:supabase_flutter/supabase_flutter.dart';

class RobotTaskDatasource {
  final SupabaseClient _client = Supabase.instance.client;

  // Checks if this session already called the robot within the last 15 minutes
  Future<bool> hasRecentRequest(String sessionId) async {
    final cutoff = DateTime.now()
        .subtract(const Duration(minutes: 15))
        .toUtc()
        .toIso8601String();

    final result = await _client
        .from('robot_tasks')
        .select()
        .eq('session_id', sessionId)
        .gte('created_at', cutoff)
        .maybeSingle();

    return result != null;
  }

  Future<void> createTakeOrderTask({
    required String robotId,
    required String tableId,
    required String sessionId,
  }) async {
    await _client.from('robot_tasks').insert({
      'robot_id': robotId,
      'task_type': 'take_order',
      'target_table_id': tableId,
      'session_id': sessionId,
      'status': 'queued',
    });
  }
}