import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ActivityLogService {
  final SupabaseClient supabaseClient;

  ActivityLogService({SupabaseClient? client})
      : supabaseClient = client ?? Supabase.instance.client;

  /// Log when a user requests access (used during registration)
  Future<void> logAccessRequested(String userID, String email) async {
    await logActivity(userID, email, 'Access requested');
  }

  /// Log a password change event
  Future<void> logPasswordChanged(String userID, String email) async {
    await logActivity(userID, email, 'Password changed');
  }

  /// Generic method to log any activity
  Future<void> logActivity(String userID, String email, String action) async {
    try {
      final logEntry = {
        'act_userid': userID,
        'email': email,
        'action': action,
        'created_at': DateTime.now().toIso8601String(),
      };

      await supabaseClient.from('activity_log').insert(logEntry);

      debugPrint('Activity logged: $action');
    } catch (e) {
      debugPrint('Error logging activity: $e');
      throw Exception('Failed to log activity');
    }
  }

  /// Fetch logs for a user
  Future<List<Map<String, dynamic>>> getActivityLogs(String userID) async {
    try {
      final result = await supabaseClient
          .from('activity_log')
          .select()
          .eq('act_userid', userID);

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      debugPrint('Error retrieving activity logs: $e');
      return [];
    }
  }
}
