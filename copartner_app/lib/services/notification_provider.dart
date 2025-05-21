import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationProvider extends ChangeNotifier {
  // Instead of a List<String>, we store a List<Map<String, dynamic>>.
  final List<Map<String, dynamic>> _notifications = [];
  final _supabase = Supabase.instance.client;

  // Expose as an unmodifiable list if you want.
  List<Map<String, dynamic>> get notifications => _notifications;

  Future<void> loadNotifications() async {
    try {
      final userID = _supabase.auth.currentUser?.id;
      if (userID == null) return;
      final response = await _supabase
          .from('notifications')
          .select()
          .eq('userid', userID)
          .order('created_at', ascending: false);
      _notifications.clear();
      _notifications.addAll(List<Map<String, dynamic>>.from(response));
      notifyListeners();
    } catch (e) {
      print('Error loading notifications: $e');
    }
  }

  /// Adds a new notification at the beginning of the list.
  /// Provide a message, and optionally a custom dateTime if needed.
  /// Otherwise, default to now.
  Future<void> addNotification({
    required String message,
    int? dateTimeMillis, // optional
    String? ticketId,
  }) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      final now = DateTime.now();
      final notification = {
        'userid': userId,
        'message': message,
        'dateTime': dateTimeMillis?.toString() ?? now.millisecondsSinceEpoch.toString(),
        'ticket_id': ticketId,
        'created_at': now.toIso8601String(),
      };
      await _supabase.from('notifications').insert(notification);
      _notifications.insert(0, notification);
      notifyListeners();
    } catch (e) {
      print('Error adding notification: $e');
    }
  }

  /// Clears all notifications.
  Future<void> clearNotifications() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;
      await _supabase
          .from('notifications')
          .delete()
          .eq('userid', userId);
      _notifications.clear();
      notifyListeners();
    } catch (e) {
      print('Error clearing notifications: $e');
    }
  }
}
