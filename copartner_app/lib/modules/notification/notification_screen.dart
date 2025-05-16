import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:copartner/modules/home/home_screen.dart';
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/services/notification_provider.dart';
import 'package:copartner/modules/chat-module/chat_screen.dart';
import 'package:intl/intl.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final Map<int, TextEditingController> _replyControllers = {};
  final Map<int, bool> _showReplyBox = {};

  @override
  void dispose() {
    for (var controller in _replyControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Safely parse the 'dateTime' value from the notification map.
  DateTime parseDateTime(dynamic dtValue) {
    if (dtValue == null) return DateTime.now();
    if (dtValue is int) {
      return DateTime.fromMillisecondsSinceEpoch(dtValue);
    }
    if (dtValue is String) {
      final asInt = int.tryParse(dtValue);
      if (asInt != null) {
        return DateTime.fromMillisecondsSinceEpoch(asInt);
      } else {
        return DateTime.tryParse(dtValue) ?? DateTime.now();
      }
    }
    return DateTime.now();
  }

  void _toggleReplyBox(int index) {
    setState(() {
      _showReplyBox[index] = !(_showReplyBox[index] ?? false);
      if (_showReplyBox[index] ?? false) {
        _replyControllers[index] ??= TextEditingController();
      }
    });
  }

  void _handleReply(BuildContext context, Map<String, dynamic> notification, int index) {
    final replyText = _replyControllers[index]?.text.trim() ?? '';
    if (replyText.isEmpty) return;

    // Add the reply to the messages
    setState(() {
      _showReplyBox[index] = false;
      _replyControllers[index]?.clear();
    });

    // Here you would typically send the reply to your backend
    // For now, we'll just mark it as replied
    context.read<NotificationProvider>().addNotification(
      message: "Reply sent: $replyText",
      dateTimeMillis: DateTime.now().millisecondsSinceEpoch,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.read<LanguageProvider>().isEnglish
              ? 'Reply sent successfully'
              : 'Matagumpay na naipadala ang sagot',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = context.watch<LanguageProvider>().isEnglish;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final notifications = context.watch<NotificationProvider>().notifications;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: isDarkMode ? Colors.grey[850] : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (context, animation, secondaryAnimation) {
                  return const HomeScreen();
                },
                transitionsBuilder: (context, animation, secondaryAnimation, child) {
                  const begin = Offset(-1.0, 0.0);
                  const end = Offset.zero;
                  const curve = Curves.easeInOut;
                  
                  var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
                  var offsetAnimation = animation.drive(tween);
                  
                  return SlideTransition(position: offsetAnimation, child: child);
                },
              ),
            );
          },
        ),
        title: RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: "CO",
                style: TextStyle(
                  fontSize: 30,
                  fontFamily: 'Alumni Sans',
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.blue.shade300 : Colors.blue.shade900,
                ),
              ),
              TextSpan(
                text: "PARTNER",
                style: TextStyle(
                  fontSize: 30,
                  fontFamily: 'Alumni Sans',
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.red.shade300 : Colors.red.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
      body: notifications.isEmpty
          ? Center(
              child: Text(
                isEnglish
                    ? "You have no notifications yet."
                    : "Wala ka pang notification.",
                style: const TextStyle(
                  fontSize: 18,
                  fontFamily: 'Alumni Sans',
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final notification = notifications[index];
                final message = notification["message"] ?? "";
                final dateTime = parseDateTime(notification["dateTime"]);
                final formattedDate = DateFormat('MM/dd/yyyy hh:mm a').format(dateTime);
                final canReply = notification["canReply"] ?? false;
                final hasReplied = notification["hasReplied"] ?? false;
                final showReply = _showReplyBox[index] ?? false;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header with mail icon
                        Row(
                          children: [
                            Icon(
                              Icons.mail_outline,
                              color: isDarkMode ? Colors.white70 : Colors.blue,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isEnglish ? "Notification" : "Notipikasyon",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Alumni Sans',
                                color: isDarkMode ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                        // Notification message
                        Text(
                          message,
                          style: TextStyle(
                            fontSize: 16,
                            fontFamily: 'Alumni Sans',
                            color: isDarkMode ? Colors.white70 : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Timestamp and Reply button
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formattedDate,
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: 'Alumni Sans',
                                color: isDarkMode ? Colors.white70 : Colors.grey[600],
                              ),
                            ),
                            if (canReply && !hasReplied)
                              TextButton.icon(
                                onPressed: () => _toggleReplyBox(index),
                                icon: Icon(
                                  showReply ? Icons.close : Icons.reply,
                                  size: 18,
                                ),
                                label: Text(
                                  showReply
                                      ? (isEnglish ? 'Cancel' : 'Kanselahin')
                                      : (isEnglish ? 'Reply' : 'Sumagot'),
                                  style: const TextStyle(
                                    fontFamily: 'Alumni Sans',
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            if (canReply && hasReplied)
                              Text(
                                isEnglish ? 'Replied' : 'Nasagot na',
                                style: TextStyle(
                                  fontFamily: 'Alumni Sans',
                                  fontSize: 14,
                                  color: isDarkMode ? Colors.white70 : Colors.grey[600],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                          ],
                        ),
                        // Reply text box
                        if (showReply)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _replyControllers[index],
                                    decoration: InputDecoration(
                                      hintText: isEnglish
                                          ? 'Type your reply...'
                                          : 'I-type ang iyong sagot...',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                    ),
                                    style: TextStyle(
                                      fontFamily: 'Alumni Sans',
                                      fontSize: 14,
                                      color: isDarkMode ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.send),
                                  onPressed: () => _handleReply(context, notification, index),
                                  color: const Color(0xFF2F3296),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
