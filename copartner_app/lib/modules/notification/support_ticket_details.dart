import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

class SupportTicketDetailsScreen extends StatefulWidget {
  final int ticketId;
  const SupportTicketDetailsScreen({Key? key, required this.ticketId}) : super(key: key);

  @override
  State<SupportTicketDetailsScreen> createState() => _SupportTicketDetailsScreenState();
}

class _SupportTicketDetailsScreenState extends State<SupportTicketDetailsScreen> {
  Map<String, dynamic>? ticketDetails;
  bool loading = true;
  String? errorMsg;

  @override
  void initState() {
    super.initState();
    _fetchTicketDetails();
  }

  Future<void> _fetchTicketDetails() async {
    setState(() { loading = true; errorMsg = null; });
    final prefs = await SharedPreferences.getInstance();
    final userID = prefs.getString('userID');
    if (userID == null) {
      setState(() {
        errorMsg = 'User not logged in.';
        loading = false;
      });
      return;
    }
    final supabase = Supabase.instance.client;
    try {
      final response = await supabase
          .from('support_ticket')
          .select()
          .eq('id', widget.ticketId)
          .eq('userid', userID)
          .maybeSingle();
      if (response == null) {
        setState(() {
          errorMsg = 'Ticket not found or you do not have access.';
          loading = false;
        });
      } else {
        setState(() {
          ticketDetails = response;
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMsg = 'Error fetching ticket details: ' + e.toString();
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text('Ticket Details', style: TextStyle(
          color: Colors.black, 
          fontFamily: 'Poppins', 
          fontWeight: FontWeight.w500, 
          fontSize: 18
          )
        ),
      ),
      body: ticketDetails == null
          ? const Center(child: Text('No details found.'))
          : Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                margin: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.10),
                      blurRadius: 10,
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Blue header
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF2F3296),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      alignment: Alignment.center,
                      child: Text(
                        'Ticket No.: #${ticketDetails?['id'] ?? ''}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _detailRow('Full Name:', ticketDetails?['full_name']),
                          _detailRow('Region:', ticketDetails?['region']),
                          _detailRow('Email:', ticketDetails?['email']),
                          _detailRow('Date Submitted:', ticketDetails?['created_at'] != null ? DateFormat('MM-dd-yyyy hh:mm a').format(DateTime.parse(ticketDetails?['created_at'])) : ''),
                          const SizedBox(height: 10),
                          _detailRow('Subject:', ticketDetails?['subject'], isBold: true),
                          const SizedBox(height: 6),
                          const Text('Description:', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 13)),
                          Padding(
                            padding: const EdgeInsets.only(left: 8, top: 2, bottom: 10),
                            child: Text(
                              ticketDetails?['description'] ?? '',
                              style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text('Attachment/s:', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 13)),
                          const SizedBox(height: 8),
                          _attachmentsGrid(ticketDetails?['imagesURL']),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _detailRow(String label, String? value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value ?? '',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _attachmentsGrid(dynamic imagesURL) {
    List<String> urls = [];
    if (imagesURL is List) {
      urls = List<String>.from(imagesURL);
    } else if (imagesURL is String && imagesURL.isNotEmpty) {
      try {
        if (imagesURL.startsWith('[')) {
          final parsed = jsonDecode(imagesURL);
          if (parsed is List) {
            urls = List<String>.from(parsed);
          }
        } else {
          urls = [imagesURL];
        }
      } catch (_) {
        urls = [imagesURL];
      }
    }
    if (urls.isEmpty) {
      // Show message if no images
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'No image attached.',
            style: TextStyle(
              fontFamily: 'Poppins',
              color: Colors.grey[600],
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: urls.length,
      itemBuilder: (context, i) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.network(
            urls[i],
            width: 90,
            height: 90,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: Color(0xFF2F3296),
            ),
          ),
        );
      },
    );
  }
} 