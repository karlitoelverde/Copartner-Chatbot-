import 'package:flutter/material.dart';

class NotificationProvider extends ChangeNotifier {
  // Instead of a List<String>, we store a List<Map<String, dynamic>>.
  final List<Map<String, dynamic>> _notifications = [];

  // Expose as an unmodifiable list if you want.
  List<Map<String, dynamic>> get notifications => _notifications;

  /// Adds a new notification at the beginning of the list.
  /// Provide a message, and optionally a custom dateTime if needed.
  /// Otherwise, default to now.
  void addNotification({
    required String message,
    int? dateTimeMillis, // optional
  }) {
    // If dateTimeMillis is null, use current time.
    final int usedDateTime =
        dateTimeMillis ?? DateTime.now().millisecondsSinceEpoch;

    final newNotification = <String, dynamic>{
      "message": message,
      "dateTime": usedDateTime,
    };

    _notifications.insert(0, newNotification);
    notifyListeners();
  }

  /// Clears all notifications.
  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }
}
