// lib/modules/chat-module/chat_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/modules/chat-module/chat_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({Key? key}) : super(key: key);
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messages = <Map<String, dynamic>>[];
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _utils = ChatUtils();

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _issues = [];
  int? _selectedCategoryId;
  int? _selectedIssueId;

  late RealtimeChannel _catChannel;
  late RealtimeChannel _issChannel;
  late RealtimeChannel _solChannel;

  @override
  void initState() {
    super.initState();
    _startConversation();
    _initRealtime();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    Supabase.instance.client.removeChannel(_catChannel);
    Supabase.instance.client.removeChannel(_issChannel);
    Supabase.instance.client.removeChannel(_solChannel);
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _messages.clear();
      _selectedCategoryId = null;
      _selectedIssueId = null;
    });
    _scrollToBottom();
    await Future.delayed(const Duration(milliseconds: 200));
    _startConversation();
  }

  void _initRealtime() {
    _catChannel = Supabase.instance.client
        .channel('realtime_categories')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'categories',
          callback: (payload) async {
            _categories = await _utils.fetchCategories();
            setState(() {
              for (var m in _messages) {
                if (m['type'] == 'category' && m['active'] == true) {
                  m['options'] =
                      _categories.map((c) => c['name'] as String).toList();
                }
              }
            });
          },
        )
        .subscribe();

    _issChannel = Supabase.instance.client
        .channel('realtime_issues')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'issues',
          callback: (payload) async {
            if (_selectedCategoryId != null) {
              _issues = await _utils.fetchIssues(_selectedCategoryId!);
              setState(() {
                for (var m in _messages) {
                  if (m['type'] == 'subCategory' && m['active'] == true) {
                    m['options'] = [
                      ..._issues.map((i) => i['title'] as String),
                      'Return'
                    ];
                  }
                }
              });
            }
          },
        )
        .subscribe();

    _solChannel = Supabase.instance.client
        .channel('realtime_solutions')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'solutions',
          callback: (payload) async {
            if (_selectedIssueId != null) {
              final rows = await _utils.fetchSolutions(_selectedIssueId!);
              final ans = _utils.formatSolution(context, rows);
              setState(() {
                if (_messages.isNotEmpty) {
                  final last = _messages.last;
                  if (last['type'] == 'solution' &&
                      last['issueId'] == _selectedIssueId) {
                    last['message'] = ans;
                  }
                }
              });
            }
          },
        )
        .subscribe();
  }

  Future<void> _tapOption(
    String chosen,
    String promptType,
    Future<void> Function() nextStep,
  ) async {
    setState(() {
      for (var m in _messages.reversed) {
        if (m['type'] == promptType && m['active'] == true) {
          m['active'] = false;
          m['selectedOption'] = chosen;
          break;
        }
      }
      _messages.add({
        'sender': 'User',
        'message': chosen,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();

    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': 'Typing...',
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();

    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    setState(() {
      if (_messages.last['message'] == 'Typing...') {
        _messages.removeLast();
      }
    });

    await nextStep();
  }

  String _formatTimestamp(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _startConversation() {
    final isEng = context.read<LanguageProvider>().isEnglish;
    final greet = isEng
        ? "Hello! I'm CoPartner, your virtual assistant. How can I help you today? 😊"
        : "Kumusta! Ako si CoPartner... Paano kita matutulungan ngayon?";
    Future.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {
        _messages.add({
          'sender': 'COPARTNER',
          'message': greet,
          'time': DateTime.now(),
          'showTime': false,
        });
      });
      _scrollToBottom();
      Future.delayed(const Duration(seconds: 2), _showCategories);
    });
  }

  Future<void> _showCategories() async {
    _categories = await _utils.fetchCategories();
    final isEng = context.read<LanguageProvider>().isEnglish;
    final prompt = isEng
        ? "Please select a category below:"
        : "Pumili ng kategorya sa ibaba:";
    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': prompt,
        'options': _categories.map((c) => c['name'] as String).toList(),
        'type': 'category',
        'active': true,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();
  }

  Future<void> _afterCategory(String name) async {
    _selectedCategoryId =
        _categories.firstWhere((c) => c['name'] == name)['id'] as int;
    _issues = await _utils.fetchIssues(_selectedCategoryId!);
    final isEng = context.read<LanguageProvider>().isEnglish;
    final prompt = isEng ? "Please select an issue:" : "Pumili ng isyu:";
    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': prompt,
        'options': [..._issues.map((i) => i['title'] as String), 'Return'],
        'type': 'subCategory',
        'active': true,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();
  }

  Future<void> _afterIssue(String title) async {
    if (title == 'Return') {
      setState(() {
        _messages.removeWhere(
            (m) => m['type'] == 'category' || m['type'] == 'subCategory');
      });
      return _showCategories();
    }
    _selectedIssueId =
        _issues.firstWhere((i) => i['title'] == title)['id'] as int;
    final rows = await _utils.fetchSolutions(_selectedIssueId!);
    final ans = _utils.formatSolution(context, rows);
    final isEng = context.read<LanguageProvider>().isEnglish;
    setState(() {
      // show the solution
      _messages.add({
        'sender': 'COPARTNER',
        'message': ans,
        'type': 'solution',
        'issueId': _selectedIssueId,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();

    // after 3s, show only the 'Start Over' button:
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': isEng ? 'Start Over?' : 'Magsimula muli?',
        'options': ['Start Over'],
        'type': 'startOver',
        'active': true,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _messages.add({
        'sender': 'User',
        'message': text,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _textController.clear();
    _scrollToBottom();

    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': 'Typing...',
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    setState(() {
      if (_messages.last['message'] == 'Typing...') {
        _messages.removeLast();
      }
    });

    final reply = await _utils.getAnswer(context, text);

    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': reply,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();
    // after free-text answers, offer "Start Over"
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    final isEng = context.read<LanguageProvider>().isEnglish;
    setState(() {
      _messages.add({
        'sender': 'COPARTNER',
        'message': isEng ? 'Start Over?' : 'Magsimula muli?',
        'options': ['Start Over'],
        'type': 'startOver',
        'active': true,
        'time': DateTime.now(),
        'showTime': false,
      });
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userBubble = isDark ? Colors.blueGrey[700]! : const Color(0xFFCCF3FC);
    final botBubble = isDark ? Colors.grey[800]! : const Color(0xFFF6F6F6);
    const borderCol = Color(0xFF30348F);

    return Scaffold(
      body: SafeArea(
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            color: isDark ? Colors.white : Colors.black,
          ),
          child: Column(
            children: [
              // Refresh button
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  children: [
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _handleRefresh,
                    ),
                  ],
                ),
              ),

              // Chat list
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _messages.length + 1,
                    itemBuilder: (c, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Ask us anything about LDIMS, or share your feedback.',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        );
                      }
                      final msg = _messages[i - 1];
                      final isUser = msg['sender'] == 'User';
                      final showTime = msg['showTime'] as bool? ?? false;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildMessageBubble(
                          msg,
                          isUser,
                          showTime,
                          userBubble,
                          botBubble,
                          borderCol,
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Input
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 15),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            color: isDark ? Colors.white : Colors.black),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: TextStyle(
                              fontFamily: 'Poppins',
                              color: isDark ? Colors.white70 : Colors.black54),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide: BorderSide(
                                color: isDark ? Colors.white : Colors.black),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                          color: Color(0xFF2F3296), shape: BoxShape.circle),
                      child: IconButton(
                        icon: const Icon(Icons.send,
                            size: 24, color: Colors.white),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(
      Map<String, dynamic> message,
      bool isUser,
      bool showTime,
      Color userBubbleColor,
      Color botBubbleColor,
      Color borderColor) {
    Widget opts = const SizedBox.shrink();
    if (message.containsKey('options')) {
      final type = message['type'] as String?;
      if (message['active'] == false && message.containsKey('selectedOption')) {
        opts = ElevatedButton(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2F3296),
          ),
          child: Text(
            message['selectedOption'],
            style: const TextStyle(
                fontSize: 15,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600),
          ),
        );
      } else if (type == 'category') {
        opts = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: (message['options'] as List<String>).map((opt) {
            return OutlinedButton(
              onPressed: () =>
                  _tapOption(opt, 'category', () => _afterCategory(opt)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: isDarkMode(context)
                      ? Colors.white70
                      : Colors.grey.shade800,
                ),
              ),
              child: Text(opt,
                  style: TextStyle(
                      fontSize: 15,
                      fontFamily: 'Poppins',
                      color:
                          isDarkMode(context) ? Colors.white : Colors.black)),
            );
          }).toList(),
        );
      } else if (type == 'subCategory') {
        opts = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: (message['options'] as List<String>).map((opt) {
            return OutlinedButton(
              onPressed: () =>
                  _tapOption(opt, 'subCategory', () => _afterIssue(opt)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: isDarkMode(context)
                      ? Colors.white70
                      : Colors.grey.shade800,
                ),
              ),
              child: Text(opt,
                  style: TextStyle(
                      fontSize: 15,
                      fontFamily: 'Poppins',
                      color:
                          isDarkMode(context) ? Colors.white : Colors.black)),
            );
          }).toList(),
        );
      } else if (type == 'startOver') {
        opts = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Start Over'].map((opt) {
            return OutlinedButton(
              onPressed: () => _tapOption(opt, 'startOver', _showCategories),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: isDarkMode(context)
                      ? Colors.white70
                      : Colors.grey.shade800,
                ),
              ),
              child: Text(opt,
                  style: TextStyle(
                      fontSize: 15,
                      fontFamily: 'Poppins',
                      color:
                          isDarkMode(context) ? Colors.white : Colors.black)),
            );
          }).toList(),
        );
      }
    }

    if (isUser) {
      return GestureDetector(
        onTap: () {
          setState(() => message['showTime'] = !(message['showTime'] ?? false));
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: userBubbleColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                message['message'],
                style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: isDarkMode(context) ? Colors.white : Colors.black),
              ),
            ),
            if (showTime)
              Padding(
                padding: const EdgeInsets.only(right: 4, top: 2),
                child: Text(
                  _formatTimestamp(message['time']),
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color:
                          isDarkMode(context) ? Colors.white70 : Colors.black),
                ),
              ),
            opts,
          ],
        ),
      );
    } else {
      return GestureDetector(
        onTap: () {
          setState(() => message['showTime'] = !(message['showTime'] ?? false));
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: isDarkMode(context) ? Colors.white70 : borderColor,
                    width: 2),
              ),
              child: const CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white,
                backgroundImage:
                    AssetImage('assets/images/copartner-noname.png'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: botBubbleColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      message['message'],
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 15,
                          color: message['message'] == 'Typing...'
                              ? Colors.grey
                              : isDarkMode(context)
                                  ? Colors.white
                                  : Colors.black),
                    ),
                  ),
                  if (showTime)
                    Padding(
                      padding: const EdgeInsets.only(left: 4, top: 2),
                      child: Text(
                        _formatTimestamp(message['time']),
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: isDarkMode(context)
                                ? Colors.white70
                                : Colors.black),
                      ),
                    ),
                  opts,
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  bool isDarkMode(BuildContext ctx) =>
      Theme.of(ctx).brightness == Brightness.dark;
}
