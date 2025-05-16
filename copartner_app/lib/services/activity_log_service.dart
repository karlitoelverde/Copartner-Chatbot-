import 'package:supabase_flutter/supabase_flutter.dart';

class ActivityLogService {
  final SupabaseClient _supabaseClient = Supabase.instance.client;

  // Function to log support ticket submission activity
  Future<void> logSupportTicketSubmitted(String userId) async {
    final now = DateTime.now();
    final formattedTimestamp =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} "
        "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";

    try {
      // Fetch the user's email from the 'user_management' table based on userId
      final response = await _supabaseClient
          .from('user_management')
          .select('email')
          .eq('userID', userId)
          .single(); // Ensure only one user is returned

      if (response == null) {
        throw Exception("User not found.");
      }

      final userEmail = response['email'];

      // Insert a new log entry into the 'activity_log' table
      final logResponse = await _supabaseClient.from('activity_log').insert([
        {
          'act_userid': userId,
          'email': userEmail,
          'action': 'Support Ticket Submitted',
          'created_at': formattedTimestamp
        }
      ]);

      if (logResponse.isEmpty) {
        throw Exception("Failed to log activity.");
      }
    } catch (e) {
      print("Error logging activity: $e");
    }
  }

  // Additional logging functions can be added here as needed
}
