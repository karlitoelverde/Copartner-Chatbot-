import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupportTicketPage extends StatefulWidget {
  const SupportTicketPage({super.key});

  @override
  State<SupportTicketPage> createState() => _SupportTicketPageState();
}

class _SupportTicketPageState extends State<SupportTicketPage> {
  List<Map<String, dynamic>> tickets = [];
  List<Map<String, dynamic>> filteredTickets = [];
  bool isLoading = true;
  int currentPage = 0;
  final int rowsPerPage = 7;
  final TextEditingController _searchController = TextEditingController();
  String? selectedStatus;
  late final RealtimeChannel _ticketSubscription;

  final filterStatusOptions = ['All', 'Pending', 'On-going', 'Resolved'];
  final ticketStatusOptions = ['Pending', 'On-going', 'Resolved'];

  @override
  void initState() {
    super.initState();
    fetchTickets();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    _ticketSubscription = Supabase.instance.client
        .channel('public:support_ticket')
        .onPostgresChanges(
            event: PostgresChangeEvent.delete,
            schema: 'public',
            table: 'support_ticket',
            callback: (payload) {
              if (mounted) {
                setState(() {
                  tickets.removeWhere((ticket) =>
                      ticket['id'].toString() ==
                      payload.oldRecord['id'].toString());
                });
              }
            })
        .subscribe();
  }

  @override
  void dispose() {
    _ticketSubscription.unsubscribe();
    _searchController.dispose();
    super.dispose();
  }

  void filterTickets(String query) {
    setState(() {
      var tempTickets = List<Map<String, dynamic>>.from(tickets);

      // Apply status filter first
      if (selectedStatus != null && selectedStatus != 'All') {
        tempTickets = tempTickets.where((ticket) {
          return ticket['status']?.toString().toLowerCase() ==
              selectedStatus?.toLowerCase();
        }).toList();
      }

      // Then apply search query
      if (query.isNotEmpty) {
        tempTickets = tempTickets.where((ticket) {
          final fullName = ticket['full_name']?.toString().toLowerCase() ?? '';
          final subject = ticket['subject']?.toString().toLowerCase() ?? '';
          final description =
              ticket['description']?.toString().toLowerCase() ?? '';
          final searchLower = query.toLowerCase();

          return fullName.contains(searchLower) ||
              subject.contains(searchLower) ||
              description.contains(searchLower);
        }).toList();
      }

      filteredTickets = tempTickets;
      currentPage = 0; // Reset to first page when filtering
    });
  }

  Future<void> fetchTickets() async {
    setState(() => isLoading = true);

    final acceptedUserIDs = await Supabase.instance.client
        .from('user_management')
        .select('userID')
        .eq('status', 'Accepted');

    final userIds = List<String>.from(acceptedUserIDs.map((u) => u['userID']));

    final response = await Supabase.instance.client
        .from('support_ticket')
        .select()
        .inFilter('userid', userIds)
        .order('created_at', ascending: false);

    setState(() {
      tickets = List<Map<String, dynamic>>.from(response);
      filteredTickets = List.from(tickets); // Initialize filtered list
      isLoading = false;
    });
  }

  Future<void> updateTicketStatus(String ticketId, String newStatus) async {
    await Supabase.instance.client
        .from('support_ticket')
        .update({'status': newStatus}).eq('id', ticketId);
    fetchTickets();
  }

  Future<void> deleteTicket(String ticketId) async {
    final bool confirm = await showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text("Confirm Delete"),
              content: const Text(
                  "Are you sure you want to delete this support ticket? This action cannot be undone."),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text("Cancel"),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                  child: const Text("Delete"),
                ),
              ],
            );
          },
        ) ??
        false;

    if (confirm) {
      try {
        // Show loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          },
        );

        // Delete from Supabase
        await Supabase.instance.client
            .from('support_ticket')
            .delete()
            .eq('id', ticketId);

        // Close loading indicator
        if (mounted) {
          Navigator.of(context).pop();
        }

        // Update local state after successful deletion
        setState(() {
          // Remove from both main list and filtered list
          tickets.removeWhere((ticket) => ticket['id'].toString() == ticketId);
          filteredTickets
              .removeWhere((ticket) => ticket['id'].toString() == ticketId);

          // Reset page if current page becomes empty
          if (currentPage > 0 &&
              currentPage * rowsPerPage >= filteredTickets.length) {
            currentPage--;
          }
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ticket permanently deleted'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        // Close loading indicator if error occurs
        if (mounted) {
          Navigator.of(context).pop();
        }

        debugPrint('Error deleting ticket: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete the ticket. Please try again.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'resolved':
        return Colors.green;
      case 'on-going':
        return Colors.orange;
      default:
        return Colors.red;
    }
  }

  void showImageDialog(dynamic imageField) async {
    List<String> imageUrls = [];

    try {
      // Check if imageField is null or empty, if so, no images to show
      if (imageField == null || imageField.toString().trim().isEmpty) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("No Images"),
            content:
                const Text("No images were attached to this support ticket."),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close")),
            ],
          ),
        );
        return;
      }

      // Check if the imageField is a String (i.e., possibly a JSON-encoded list of image URLs)
      if (imageField is String) {
        try {
          final decoded = json
              .decode(imageField); // Attempt to decode the string into a list
          if (decoded is List) {
            imageUrls = List<String>.from(
                decoded); // Successfully decoded list of image URLs
          } else {
            imageUrls = [imageField]; // If not a list, treat it as a single URL
          }
        } catch (e) {
          debugPrint("Error decoding JSON: $e");
          imageUrls = [
            imageField
          ]; // In case of decoding failure, treat it as a single URL
        }
      } else if (imageField is List) {
        // If the imageField is already a list, use it as it is
        imageUrls = List<String>.from(imageField);
      }

      // Filter out any null or empty URLs from the list
      imageUrls = imageUrls
          .where((url) => url != null && url.trim().isNotEmpty)
          .toList();

      // If no valid image URLs were found, show the "No Images" dialog
      if (imageUrls.isEmpty) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("No Images"),
            content:
                const Text("No images were attached to this support ticket."),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close")),
            ],
          ),
        );
        return;
      }

      // Proceed to display the images if valid URLs were found
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Attached Images"),
          content: SizedBox(
            width: 500, // Fixed width for the modal
            height: 400, // Fixed height for the modal
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: imageUrls.length,
              itemBuilder: (context, index) {
                final url = imageUrls[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Image.network(
                    url, // Direct URL for public bucket images
                    fit: BoxFit
                        .contain, // Ensures the image fits within the modal
                    width: 300, // Fixed width to fit inside modal size
                    height: 400, // Fixed height to fit inside modal size
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Text("Could not display image");
                    },
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close")),
          ],
        ),
      );
    } catch (e) {
      debugPrint("Error displaying images: $e");
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Error"),
          content: const Text("An error occurred while loading the images."),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close")),
          ],
        ),
      );
    }
  }

  void showTicketDetails(Map<String, dynamic> ticket) async {
    // Show the dialog first with loading state for email
    late BuildContext dialogContext;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        dialogContext = context;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Ticket Details"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Full Name: ${ticket['full_name']}",
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  FutureBuilder<String>(
                    future: fetchUserEmail(ticket['userid']),
                    builder: (context, snapshot) {
                      String emailText = "Email: Loading...";
                      if (snapshot.hasData) {
                        emailText = "Email: ${snapshot.data}";
                      } else if (snapshot.hasError) {
                        emailText = "Email: Error fetching email";
                      }
                      return Text(emailText,
                          style: const TextStyle(fontSize: 16));
                    },
                  ),
                  const SizedBox(height: 8),
                  Text("Subject: ${ticket['subject']}",
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  Text("Description: ${ticket['description']}",
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  Text("Status: ${ticket['status']}",
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 8),
                  Text("Created At: ${ticket['created_at']}",
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => showImageDialog(ticket['imagesURL']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: const Text("View Images",
                              style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<String> fetchUserEmail(String userId) async {
    try {
      final response = await Supabase.instance.client
          .from('user_management')
          .select('email')
          .eq('userID', userId)
          .single();

      return response?['email'] ?? "Email not found";
    } catch (e) {
      debugPrint('Error fetching user email: $e');
      return "Error fetching email";
    }
  }

  void navigateToChat(Map<String, dynamic> ticket) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SupportTicketChat(
          ticketId: ticket['id'].toString(),
          userId: ticket['userid'],
          subject: ticket['subject'],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final startIndex = currentPage * rowsPerPage;
    final paginatedTickets = filteredTickets.isEmpty
        ? []
        : filteredTickets.skip(startIndex).take(rowsPerPage).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Support Ticket Management',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black12, blurRadius: 8)
                      ],
                    ),
                    child: Column(
                      children: [
                        // Search and Filter Row
                        Row(
                          children: [
                            // Search Bar
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _searchController,
                                onChanged: filterTickets,
                                decoration: InputDecoration(
                                  hintText:
                                      'Search by name, subject, or description...',
                                  prefixIcon: const Icon(Icons.search),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Status Filter
                            Expanded(
                              flex: 1,
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade400),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedStatus ?? 'All',
                                    isExpanded: true,
                                    hint: const Text('Filter by Status'),
                                    items: filterStatusOptions
                                        .map((String status) {
                                      return DropdownMenuItem<String>(
                                        value: status,
                                        child: Text(status),
                                      );
                                    }).toList(),
                                    onChanged: (String? newValue) {
                                      setState(() {
                                        selectedStatus = newValue;
                                        filterTickets(_searchController.text);
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: filteredTickets.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.search_off,
                                        size: 48,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No tickets found for "${_searchController.text}"',
                                        style: const TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      if (selectedStatus != null &&
                                          selectedStatus != 'All')
                                        Text(
                                          'Status filter: $selectedStatus',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey,
                                          ),
                                        ),
                                    ],
                                  ),
                                )
                              : Column(
                                  children: [
                                    Expanded(
                                      child: Scrollbar(
                                        thumbVisibility: true,
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: DataTable(
                                            headingRowColor:
                                                MaterialStateProperty.all(
                                                    Colors.grey[100]),
                                            dataRowHeight: 60,
                                            columnSpacing: 32.0,
                                            columns: const [
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'No',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                                numeric: true,
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Full Name',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Subject',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Description',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Images',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Date',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Status',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                              DataColumn(
                                                label: Center(
                                                  child: Text(
                                                    'Actions',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold),
                                                    textAlign: TextAlign.center,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            rows: List.generate(
                                                paginatedTickets.length,
                                                (index) {
                                              final ticket =
                                                  paginatedTickets[index];
                                              return DataRow(
                                                cells: [
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      child: Text(
                                                        '${startIndex + index + 1}',
                                                        style: const TextStyle(
                                                            fontSize: 10),
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      width: 100,
                                                      child: Text(
                                                        ticket['full_name'] ??
                                                            '-',
                                                        style: const TextStyle(
                                                            fontSize: 12),
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      width: 120,
                                                      child: Text(
                                                        ticket['subject'] ??
                                                            '-',
                                                        style: const TextStyle(
                                                            fontSize: 12),
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      width: 180,
                                                      child: Text(
                                                        (ticket['description'] ??
                                                                        '-')
                                                                    .toString()
                                                                    .length >
                                                                40
                                                            ? '${ticket['description'].toString().substring(0, 40)}...'
                                                            : ticket[
                                                                    'description'] ??
                                                                '-',
                                                        style: const TextStyle(
                                                            fontSize: 12),
                                                        textAlign:
                                                            TextAlign.center,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      child: OutlinedButton(
                                                        onPressed: () =>
                                                            showImageDialog(
                                                                ticket[
                                                                    'imagesURL']),
                                                        child: const Text(
                                                            "View",
                                                            style: TextStyle(
                                                                fontSize: 12)),
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      child: Text(
                                                        ticket['created_at'] !=
                                                                null
                                                            ? DateTime.tryParse(
                                                                        ticket['created_at']
                                                                            .toString())
                                                                    ?.toLocal()
                                                                    .toString()
                                                                    .split(
                                                                        ' ')[0] ??
                                                                ticket['created_at'].toString()
                                                            : '-',
                                                        style: const TextStyle(
                                                            fontSize: 12),
                                                        textAlign:
                                                            TextAlign.center,
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 12,
                                                                vertical: 6),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: getStatusColor(
                                                                  ticket[
                                                                      'status'])
                                                              .withOpacity(0.1),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(12),
                                                        ),
                                                        child:
                                                            DropdownButtonHideUnderline(
                                                          child: DropdownButton<
                                                              String>(
                                                            value: toTitleCase(
                                                                ticket[
                                                                    'status']),
                                                            isDense: true,
                                                            icon: const Icon(Icons
                                                                .arrow_drop_down),
                                                            style: TextStyle(
                                                                fontSize: 12,
                                                                color: getStatusColor(
                                                                    ticket[
                                                                        'status'])),
                                                            dropdownColor:
                                                                Colors.white,
                                                            items: ticketStatusOptions
                                                                .map((s) => DropdownMenuItem(
                                                                    value: s,
                                                                    child: Text(
                                                                        s,
                                                                        style: TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            color:
                                                                                getStatusColor(s)))))
                                                                .toList(),
                                                            onChanged: (value) {
                                                              if (value !=
                                                                  null) {
                                                                updateTicketStatus(
                                                                    ticket['id']
                                                                        .toString(),
                                                                    value);
                                                              }
                                                            },
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataCell(
                                                    Container(
                                                      alignment:
                                                          Alignment.center,
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        children: [
                                                          ElevatedButton(
                                                            onPressed: () =>
                                                                showTicketDetails(
                                                                    ticket),
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor:
                                                                  Colors.blue,
                                                              shape: RoundedRectangleBorder(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              12)),
                                                            ),
                                                            child: const Text(
                                                                "View",
                                                                style: TextStyle(
                                                                    color: Colors
                                                                        .white,
                                                                    fontSize:
                                                                        12)),
                                                          ),
                                                          const SizedBox(
                                                              width: 8),
                                                          ElevatedButton.icon(
                                                            onPressed: () =>
                                                                navigateToChat(
                                                                    ticket),
                                                            icon: const Icon(
                                                                Icons.chat,
                                                                size: 16),
                                                            label: const Text(
                                                                "Chat",
                                                                style: TextStyle(
                                                                    fontSize:
                                                                        12)),
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor:
                                                                  Colors.green,
                                                              shape: RoundedRectangleBorder(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              12)),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 8),
                                                          ElevatedButton.icon(
                                                            onPressed: () =>
                                                                deleteTicket(
                                                                    ticket['id']
                                                                        .toString()),
                                                            icon: const Icon(
                                                                Icons
                                                                    .delete_forever,
                                                                size: 16),
                                                            label: const Text(
                                                                "Delete",
                                                                style: TextStyle(
                                                                    fontSize:
                                                                        12)),
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor:
                                                                  Colors.red,
                                                              shape: RoundedRectangleBorder(
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              12)),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              );
                                            }),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Text(
                                          filteredTickets.isEmpty
                                              ? "0 of 0"
                                              : "${(startIndex + 1).clamp(1, filteredTickets.length)} of ${filteredTickets.length} ",
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.chevron_left),
                                          onPressed: currentPage > 0
                                              ? () =>
                                                  setState(() => currentPage--)
                                              : null,
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.chevron_right),
                                          onPressed: startIndex + rowsPerPage <
                                                  filteredTickets.length
                                              ? () =>
                                                  setState(() => currentPage++)
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
  }

  String toTitleCase(String input) {
    return input.isEmpty
        ? input
        : input[0].toUpperCase() + input.substring(1).toLowerCase();
  }
}

class SupportTicketChat extends StatefulWidget {
  final String ticketId;
  final String userId;
  final String subject;

  const SupportTicketChat({
    Key? key,
    required this.ticketId,
    required this.userId,
    required this.subject,
  }) : super(key: key);

  @override
  State<SupportTicketChat> createState() => _SupportTicketChatState();
}

class _SupportTicketChatState extends State<SupportTicketChat> {
  final TextEditingController _messageController = TextEditingController();
  List<Map<String, dynamic>> messages = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchMessages();
  }

  Future<void> fetchMessages() async {
    setState(() => isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('support_ticket_messages')
          .select()
          .eq('ticket_id', widget.ticketId)
          .order('created_at');

      setState(() {
        messages = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching messages: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    try {
      final user = Supabase.instance.client.auth.currentUser;

      // Send the message
      await Supabase.instance.client.from('support_ticket_messages').insert({
        'ticket_id': widget.ticketId,
        'user_id': user?.id,
        'message': message,
        'is_admin': true,
      });

      // Get the ticket details to fetch the user ID
      final ticketResponse = await Supabase.instance.client
          .from('support_ticket')
          .select('userid, subject')
          .eq('id', widget.ticketId)
          .single();

      if (ticketResponse != null) {
        final userId = ticketResponse['userid'];
        final subject = ticketResponse['subject'];
        final now = DateTime.now();

        // Add notification for the user
        await Supabase.instance.client.from('notifications').insert({
          'userid': userId,
          'message': 'Admin has replied to your support ticket: $subject',
          'dateTime': now.millisecondsSinceEpoch.toString(),
          'ticketId': widget.ticketId,
          'created_at': now.toIso8601String(),
        });
      }

      _messageController.clear();
      fetchMessages();
    } catch (e) {
      debugPrint('Error sending message: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Chat - ${widget.subject}'),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    reverse: true,
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[messages.length - 1 - index];
                      final isAdmin = message['is_admin'] ?? false;

                      return Align(
                        alignment: isAdmin
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                isAdmin ? Colors.blue[100] : Colors.grey[300],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: isAdmin
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(
                                message['message'],
                                style: const TextStyle(fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateTime.parse(message['created_at'])
                                    .toLocal()
                                    .toString()
                                    .split('.')[0],
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 3,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () => sendMessage(_messageController.text),
                  color: Colors.blue,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}
