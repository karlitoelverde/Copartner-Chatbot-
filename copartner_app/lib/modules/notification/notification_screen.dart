import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:copartner/modules/home/home_screen.dart';
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/modules/notification/exclusive_chat_screen.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support_ticket_details.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<Map<String, dynamic>> _tickets = [];
  bool _loading = true;
  String? _userID;
  bool _showLegend = false;

  @override
  void initState() {
    super.initState();
    _initializeAndFetchTickets();
  }

  Future<void> _initializeAndFetchTickets() async {
    if (_userID == null) {
      final prefs = await SharedPreferences.getInstance();
      _userID = prefs.getString('userID');
      print('User ID from SharedPreferences: $_userID'); // Debug log
    }

    if (_userID == null) {
      print('No user ID found in SharedPreferences'); // Debug log
      if (!mounted) return;
      setState(() {
        _tickets = [];
        _loading = false;
      });
      return;
    }

    await _fetchTickets(_userID!);
  }

  Future<void> _fetchTickets(String userID) async {
    final supabase = Supabase.instance.client;
    try {
      print('Fetching tickets for user: $userID');
      final response = await supabase
          .from('support_ticket')
          .select()
          .eq('userid', userID)
          .order('created_at', ascending: false);

      print('Response from Supabase: $response');

      if (!mounted) return;
      setState(() {
        _tickets = List<Map<String, dynamic>>.from(response);
        _loading = false;
      });
      print('Number of tickets fetched: ${_tickets.length}');
    } catch (e) {
      print('Error fetching tickets: $e');
      if (!mounted) return;
      setState(() {
        _tickets = [];
        _loading = false;
      });
    }
  }

  Future<void> _refreshTickets() async {
    setState(() => _loading = true);
    await _initializeAndFetchTickets();
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = context.watch<LanguageProvider>().isEnglish;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                  const begin = Offset(-1.0, 0.0);
                  const end = Offset.zero;
                  const curve = Curves.easeInOut;
                  var tween = Tween(begin: begin, end: end)
                      .chain(CurveTween(curve: curve));
                  var offsetAnimation = animation.drive(tween);
                  return SlideTransition(
                      position: offsetAnimation, child: child);
                },
              ),
            );
          },
        ),
        title: const Text(
          'Notification',
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.help_outline,
              color: _showLegend ? Theme.of(context).primaryColor : Colors.grey,
            ),
            onPressed: () {
              setState(() {
                _showLegend = !_showLegend;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshTickets,
          ),
        ],
      ),
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      children: [
                        Expanded(
                          child: ListView(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            children: [
                              if (_tickets.isNotEmpty)
                                ..._tickets.map((ticket) {
                                  final bool chatStarted =
                                      ticket['chat_started'] == true;
                                  final String status = chatStarted
                                      ? 'OPEN'
                                      : (ticket['status']
                                              ?.toString()
                                              .toUpperCase() ??
                                          'PENDING');
                                  Color indicatorColor = getStatusColor(status);
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 6),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(14),
                                      onTap: () {
                                        if (status == 'OPEN') {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  ExclusiveChatScreen(
                                                ticketId: ticket['id'],
                                                ticketDetails: ticket,
                                              ),
                                            ),
                                          );
                                        } else {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  SupportTicketDetailsScreen(
                                                      ticketId: ticket['id']),
                                            ),
                                          );
                                        }
                                      },
                                      child: Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: const BorderRadius.only(
                                            topRight: Radius.circular(14),
                                            bottomRight: Radius.circular(14),
                                            topLeft: Radius.circular(0),
                                            bottomLeft: Radius.circular(0),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.10),
                                              blurRadius: 10,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Status indicator
                                            Container(
                                              width: 6,
                                              height: 100,
                                              decoration: BoxDecoration(
                                                color: indicatorColor,
                                                borderRadius:
                                                    const BorderRadius.only(
                                                  topLeft: Radius.circular(0),
                                                  bottomLeft:
                                                      Radius.circular(0),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            // Envelope icon
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 18),
                                              child: Icon(Icons.mail,
                                                  size: 28,
                                                  color: Colors.black54),
                                            ),
                                            const SizedBox(width: 16),
                                            // Main content
                                            Expanded(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 16,
                                                        horizontal: 0),
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Your support ticket has been submitted!',
                                                      style: TextStyle(
                                                        fontFamily: 'Poppins',
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontSize: constraints
                                                                    .maxHeight <
                                                                600
                                                            ? 12
                                                            : 14,
                                                        color: Colors.black,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          'Subject:',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: constraints
                                                                        .maxHeight <
                                                                    600
                                                                ? 11
                                                                : 12,
                                                            color:
                                                                Colors.black87,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Expanded(
                                                          child: Text(
                                                            ticket['subject'] ??
                                                                '',
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  'Poppins',
                                                              fontSize:
                                                                  constraints.maxHeight <
                                                                          600
                                                                      ? 11
                                                                      : 12,
                                                              color: Colors
                                                                  .black87,
                                                            ),
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          'Ticket No.:',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: constraints
                                                                        .maxHeight <
                                                                    600
                                                                ? 11
                                                                : 12,
                                                            color:
                                                                Colors.black87,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          ticket['id'] != null
                                                              ? '#${ticket['id']}'
                                                              : '',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontSize: constraints
                                                                        .maxHeight <
                                                                    600
                                                                ? 11
                                                                : 12,
                                                            color:
                                                                Colors.black87,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          'Status:',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: constraints
                                                                        .maxHeight <
                                                                    600
                                                                ? 11
                                                                : 12,
                                                            color:
                                                                Colors.black87,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          status,
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontSize: constraints
                                                                        .maxHeight <
                                                                    600
                                                                ? 11
                                                                : 12,
                                                            color:
                                                                Colors.black87,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment.end,
                                                      children: [
                                                        Text(
                                                          ticket['created_at'] !=
                                                                  null
                                                              ? DateFormat(
                                                                      'MMM dd, yyyy  hh:mm a')
                                                                  .format(DateTime
                                                                      .parse(ticket[
                                                                          'created_at']))
                                                              : '',
                                                          style: TextStyle(
                                                            fontFamily:
                                                                'Poppins',
                                                            fontSize: constraints
                                                                        .maxHeight <
                                                                    600
                                                                ? 9
                                                                : 11,
                                                            color: Colors.grey,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              if (_tickets.isEmpty)
                                Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        isEnglish
                                            ? "No support tickets found."
                                            : "Walang support ticket na nahanap.",
                                        style: const TextStyle(
                                            fontSize: 18,
                                            fontFamily: 'Alumni Sans'),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: _refreshTickets,
                                        child: Text(isEnglish
                                            ? "Refresh"
                                            : "I-refresh"),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
          if (_showLegend)
            Positioned(
              top: -4,
              right: 22,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 200,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.help_outline,
                              size: 20, color: Colors.grey[700]),
                          const SizedBox(width: 8),
                          Text(
                            'Ticket Status',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _buildStatusItem(
                              'Resolved', getStatusColor('RESOLVED')),
                          _buildStatusItem(
                              'Pending', getStatusColor('PENDING')),
                          _buildStatusItem('Open', getStatusColor('OPEN')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color getStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'RESOLVED':
        return const Color(0xFF2F3296);
      case 'PENDING':
        return const Color(0xFF962F2F);
      case 'OPEN':
        return const Color(0xFFD4DC5B);
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatusItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
