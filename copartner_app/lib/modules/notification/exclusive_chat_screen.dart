import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/modules/notification/notification_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import 'dart:convert';

class ExclusiveChatScreen extends StatefulWidget {
  final dynamic ticketId;
  final Map<String, dynamic> ticketDetails;

  const ExclusiveChatScreen({
    Key? key,
    required this.ticketId,
    required this.ticketDetails,
  }) : super(key: key);

  @override
  State<ExclusiveChatScreen> createState() => _ExclusiveChatScreenState();
}

class _ExclusiveChatScreenState extends State<ExclusiveChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  bool _showDetails = false;
  final _supabase = Supabase.instance.client;
  late RealtimeChannel _chatChannel;
  final _imagePicker = ImagePicker();
  bool _isUploading = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _initializeSession();
  }

  Future<void> _initializeSession() async {
    try {
      // Get current user ID directly from widget.ticketDetails
      _currentUserId = widget.ticketDetails['userid']?.toString();
      debugPrint('User ID from ticket details: $_currentUserId');

      if (_currentUserId == null) {
        // Fallback to current session if not found in ticket details
        _currentUserId = _supabase.auth.currentUser?.id;
        debugPrint('User ID from current session: $_currentUserId');
  }

      if (_currentUserId != null) {
        // Now that we have the user ID, we can proceed with initialization
        _setupRealtimeSubscription();
        await _loadMessages();
      } else {
        debugPrint('Error: No user ID found in both ticket details and current session');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: Unable to initialize chat. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error initializing session: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildErrorPlaceholder() {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 8),
          Text(
            'Image not available',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
              fontFamily: 'Poppins',
            ),
          ),
          TextButton(
            onPressed: () {
              // Add retry logic here if needed
            },
            child: Text(
              'View image',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 12,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _parseImageUrl(dynamic url) {
    if (url == null) return '';
    
    try {
      // If the URL is a JSON string (array), parse it
      if (url.toString().startsWith('[') && url.toString().endsWith(']')) {
        final List<dynamic> urls = json.decode(url.toString());
        if (urls.isNotEmpty) {
          url = urls[0];
        }
      }
      
      String imageUrl = url.toString();
      
      // Ensure URL is properly formatted
      if (!imageUrl.startsWith('http')) {
        imageUrl = 'https://$imageUrl';
      }
      
      // Parse and re-encode the URL
      final uri = Uri.parse(imageUrl);
      return Uri(
        scheme: uri.scheme,
        host: uri.host,
        path: uri.pathSegments.map(Uri.encodeComponent).join('/'),
        query: uri.query,
      ).toString();
    } catch (e) {
      debugPrint('URL parsing error: $e');
      return '';
    }
  }

  void _setupRealtimeSubscription() {
    debugPrint('Setting up realtime subscription with user ID: $_currentUserId');
    _chatChannel = _supabase
        .channel('chat_${widget.ticketId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'support_ticket_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'ticket_id',
            value: widget.ticketId.toString(),
          ),
          callback: (payload) {
            final message = payload.newRecord;
            if (message != null) {
              setState(() {
                _messages.add(Map<String, dynamic>.from(message));
              });
              _scrollToBottom();
            }
          },
        )
        .subscribe();
  }

  Future<void> _loadMessages() async {
    try {
      debugPrint('Loading messages for ticket ID: ${widget.ticketId}');
      final response = await _supabase
          .from('support_ticket_messages')
          .select()
          .eq('ticket_id', widget.ticketId.toString())
          .order('created_at', ascending: true);
      
      setState(() {
        _messages = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
      _scrollToBottom();
      debugPrint('Loaded ${_messages.length} messages');
    } catch (e) {
      debugPrint('Error loading messages: $e');
      setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
  }

  Future<void> _sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    if (_currentUserId == null) {
      debugPrint('Attempting to reinitialize session before sending message');
      await _initializeSession();
      
      if (_currentUserId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: Unable to send message. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      debugPrint('Sending message for user ID: $_currentUserId');
      debugPrint('Ticket ID: ${widget.ticketId}');
      
      final response = await _supabase.from('support_ticket_messages').insert({
        'ticket_id': widget.ticketId.toString(),
        'user_id': _currentUserId,
        'message': message.trim(),
        'is_admin': false,
        'is_image': false,
      }).select();
      
      debugPrint('Message sent successfully: $response');
      
      _messageController.clear();
      
      if (response != null && response.isNotEmpty) {
        setState(() {
          _messages.add(Map<String, dynamic>.from(response.first));
        });
      }
      
      _scrollToBottom();
    } catch (e) {
      debugPrint('Error sending message: $e');
      if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sending message: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
      );
    }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    if (_isUploading) return;

    if (_currentUserId == null) {
      debugPrint('Attempting to reinitialize session before uploading image');
      await _initializeSession();
      
      if (_currentUserId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: Unable to upload image. Please try again.'),
              backgroundColor: Colors.red,
      ),
    );
  }
        return;
      }
    }

    try {
      setState(() => _isUploading = true);
      
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1024, // Limit image size
        maxHeight: 1024,
      );
      
      if (pickedFile != null) {
        debugPrint('Image picked: ${pickedFile.path}');
        
        // Read file as bytes
        final bytes = await pickedFile.readAsBytes();
        final size = bytes.length;
        debugPrint('Image size: ${(size / 1024).toStringAsFixed(2)} KB');

        // Check file size (limit to 5MB)
        if (size > 5 * 1024 * 1024) {
          throw Exception('Image size too large. Please select an image under 5MB.');
        }

        final fileName = 'chat_image_${DateTime.now().millisecondsSinceEpoch}.jpg';
        debugPrint('Uploading image: $fileName');
        
        // Upload image to Supabase Storage
        try {
          final response = await _supabase.storage
              .from('support-ticket-chat-images')
              .uploadBinary(
                fileName,
                bytes,
                fileOptions: FileOptions(
                  contentType: 'image/jpeg',
                  upsert: false,
                ),
              );
              
          debugPrint('Upload response: $response');
              
          if (response.isEmpty) throw Exception('Upload failed');
          
          // Get the public URL
          final imageUrl = _supabase.storage
              .from('support-ticket-chat-images')
              .getPublicUrl(fileName);
              
          debugPrint('Image URL: $imageUrl');
              
          // Send message with image
          final messageResponse = await _supabase.from('support_ticket_messages').insert({
            'ticket_id': widget.ticketId.toString(),
            'user_id': _currentUserId,
            'message': imageUrl,
            'is_admin': false,
            'is_image': true,
          }).select();
          
          debugPrint('Message with image sent successfully: $messageResponse');

          if (messageResponse != null && messageResponse.isNotEmpty) {
            setState(() {
              _messages.add(Map<String, dynamic>.from(messageResponse.first));
            });
            _scrollToBottom();
          }
        } catch (uploadError) {
          debugPrint('Error during upload: $uploadError');
          throw Exception('Failed to upload image: ${uploadError.toString()}');
        }
      }
    } catch (e) {
      debugPrint('Error uploading image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().contains('Exception:') 
                  ? e.toString().replaceAll('Exception:', '').trim()
                  : 'Error uploading image: ${e.toString()}'
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
              ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _supabase.removeChannel(_chatChannel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const NotificationScreen()),
          ),
        ),
        title: const Text(
          'Support Chat',
          style: TextStyle(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFamily: 'Poppins',
          ),
        ),
      ),
      body: Column(
          children: [
          // Ticket Details Header
          Container(
                padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.black12),
              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                Row(
                  children: [
                    Text(
                      'Status: ',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Text(
                      widget.ticketDetails['status']?.toString().toUpperCase() ?? 'PENDING',
                      style: const TextStyle(
                        color: Color(0xFF2F963B),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const Spacer(),
                    Text(
                      widget.ticketDetails['created_at'] != null
                          ? DateFormat('MMM dd, yyyy hh:mm a')
                              .format(DateTime.parse(widget.ticketDetails['created_at']))
                          : '',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'Subject: ',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.ticketDetails['subject'] ?? '',
                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 14,
                          fontFamily: 'Poppins',
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _showDetails ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                        color: Colors.grey[600],
                      ),
                      onPressed: () => setState(() => _showDetails = !_showDetails),
                    ),
                  ],
                ),
                if (_showDetails) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Description:',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.ticketDetails['description'] ?? '',
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 14,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  if (widget.ticketDetails['imagesURL'] != null) ...[
                    const SizedBox(height: 16),
                                  Text(
                      'Attached Images:',
                                    style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 100,
                      child: Builder(
                        builder: (context) {
                          List<String> imageUrls = [];
                          if (widget.ticketDetails['imagesURL'] is String) {
                            try {
                              final decoded = json.decode(widget.ticketDetails['imagesURL']);
                              if (decoded is List) {
                                imageUrls = decoded.map((e) => e.toString()).toList();
                              } else {
                                imageUrls = [widget.ticketDetails['imagesURL']];
                              }
                            } catch (e) {
                              imageUrls = [widget.ticketDetails['imagesURL']];
                            }
                          } else if (widget.ticketDetails['imagesURL'] is List) {
                            imageUrls = widget.ticketDetails['imagesURL'].map((e) => e.toString()).toList();
                          }

                          return ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: imageUrls.length,
                            itemBuilder: (context, index) {
                              final imageUrl = _parseImageUrl(imageUrls[index]);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () => _showFullImage(context, imageUrl),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(
                                      imageUrl,
                                      height: 100,
                                      width: 100,
                                      fit: BoxFit.cover,
                                      loadingBuilder: (context, child, loadingProgress) {
                                        if (loadingProgress == null) return child;
                                        return Container(
                                          height: 100,
                                          width: 100,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        );
                                      },
                                      errorBuilder: (context, error, stackTrace) {
                                        debugPrint('Preview image error: $error');
                                        return Container(
                                          height: 100,
                                          width: 100,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.image_not_supported_outlined,
                                                color: Colors.grey[400],
                                                size: 32,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'Image error',
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontSize: 12,
                                                  fontFamily: 'Poppins',
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ),
                              );
                            },
                          );
                        },
                            ),
                          ),
                        ],
                        ],
                      ],
                    ),
          ),

          // Chat Messages
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) => _buildMessage(_messages[index]),
              ),
            ),

            // Message Input
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  ),
              ],
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: _isUploading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                      : const Icon(Icons.image, color: Colors.blue),
                    onPressed: _isUploading ? null : _pickAndUploadImage,
                  ),
                  Expanded(
                    child: TextField(
                    controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                      fillColor: Colors.grey[100],
                        contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                        ),
                      ),
                    onSubmitted: (text) {
                      if (text.trim().isNotEmpty) {
                        _sendMessage(text);
                      }
                    },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: () {
                    final text = _messageController.text;
                    if (text.trim().isNotEmpty) {
                      _sendMessage(text);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessage(Map<String, dynamic> message) {
    final isAdmin = message['is_admin'] ?? false;
    final isImage = message['is_image'] ?? false;
    
    return Align(
      alignment: isAdmin ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: isAdmin ? MainAxisAlignment.start : MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isAdmin) ...[
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.white,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF2F3296),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/copartner-noname.png',
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: isAdmin ? Colors.white : const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(isAdmin ? 0 : 20),
                    topRight: Radius.circular(isAdmin ? 20 : 0),
                    bottomLeft: const Radius.circular(20),
                    bottomRight: const Radius.circular(20),
                  ),
                  border: isAdmin ? Border.all(color: Colors.grey[300]!) : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isAdmin)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Text(
                          'CoPartner Admin',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Color(0xFF1F1F1F),
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                    if (isImage)
                      GestureDetector(
                        onTap: () => _showFullImage(context, message['message']),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Builder(
                            builder: (context) {
                              final imageUrl = _parseImageUrl(message['message']);
                              if (imageUrl.isEmpty) {
                                return _buildErrorPlaceholder();
                              }
                              
                              return Image.network(
                                imageUrl,
                                width: 200,
                                height: 200,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    width: 200,
                                    height: 200,
                                    decoration: BoxDecoration(
                                      color: Colors.grey[200],
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        value: loadingProgress.expectedTotalBytes != null
                                            ? loadingProgress.cumulativeBytesLoaded /
                                                loadingProgress.expectedTotalBytes!
                                            : null,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  debugPrint('Image error: $error');
                                  return _buildErrorPlaceholder();
                                },
                              );
                            },
                          ),
                        ),
                      )
                    else
                      Text(
                        message['message'] ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          color: isAdmin ? Colors.black87 : Colors.black,
                          fontFamily: 'Poppins',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullImage(BuildContext context, dynamic messageUrl) {
    String imageUrl = '';
    try {
      // If the URL is a JSON string (array), parse it
      if (messageUrl.toString().startsWith('[') && messageUrl.toString().endsWith(']')) {
        final List<dynamic> urls = json.decode(messageUrl.toString());
        if (urls.isNotEmpty) {
          messageUrl = urls[0];
        }
      }
      
      imageUrl = messageUrl.toString();
      
      // Ensure URL is properly formatted
      if (!imageUrl.startsWith('http')) {
        imageUrl = 'https://$imageUrl';
      }
      
      // Parse and re-encode the URL
      final uri = Uri.parse(imageUrl);
      final encodedUrl = Uri(
        scheme: uri.scheme,
        host: uri.host,
        path: uri.pathSegments.map(Uri.encodeComponent).join('/'),
        query: uri.query,
      ).toString();

      showDialog(
        context: context,
        builder: (context) => Dialog(
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
              maxWidth: MediaQuery.of(context).size.width * 0.9,
            ),
            child: Image.network(
              encodedUrl,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(child: CircularProgressIndicator());
              },
              errorBuilder: (context, error, stackTrace) {
                debugPrint('Full image error: $error');
                return const Center(child: Icon(Icons.error));
              },
            ),
          ),
        ),
      );
    } catch (e) {
      debugPrint('URL parsing error in full image view: $e');
      debugPrint('Original URL: $messageUrl');
      debugPrint('Parsed URL: $imageUrl');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error loading image')),
      );
    }
  }
} 