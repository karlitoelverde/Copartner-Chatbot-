import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/services/notification_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

class SupportTicketScreen extends StatefulWidget {
  const SupportTicketScreen({Key? key}) : super(key: key);

  @override
  State<SupportTicketScreen> createState() => _SupportTicketScreenState();
}

class _SupportTicketScreenState extends State<SupportTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _regionController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  final List<File> _attachedImages = [];
  bool _isLoading = false;
  int _currentMessageIndex = 0;
  Timer? _messageTimer;

  final List<String> _messages = [
    "According to ITMS PCPT Carolino – For easy troubleshooting: Just provide complete details of the issue, user details, process in LDIMS, serial number (firearms), etc.",
    "Please ensure all required fields are filled out accurately to help us assist you better.",
    "Our support team typically responds within 24-48 hours during business days.",
    "For urgent matters, please contact your immediate supervisor or the ITMS office directly.",
  ];

  @override
  void initState() {
    super.initState();
    _startMessageRotation();
  }

  @override
  void dispose() {
    _messageTimer?.cancel();
    _nameController.dispose();
    _regionController.dispose();
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _startMessageRotation() {
    _messageTimer = Timer.periodic(const Duration(seconds: 7), (timer) {
      setState(() {
        _currentMessageIndex = (_currentMessageIndex + 1) % _messages.length;
      });
    });
  }

  Widget _buildChatMessage() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final bgColor = isDarkMode ? Colors.grey[800] : Colors.grey[200];

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isDarkMode ? Colors.white70 : Colors.grey[400]!,
                width: 2,
              ),
            ),
            child: const CircleAvatar(
              radius: 20,
              backgroundColor: Colors.white,
              backgroundImage: AssetImage('assets/images/copartner-noname.png'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _messages[_currentMessageIndex],
                style: TextStyle(
                  color: textColor,
                  fontSize: 13,
                  fontFamily: 'Poppins',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    if (_attachedImages.length >= 5) {
      final isEnglish =
          Provider.of<LanguageProvider>(context, listen: false).isEnglish;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isEnglish
            ? "You can only upload up to 5 images."
            : "Maaari ka lamang mag-upload ng maximum na 5 larawan."),
        backgroundColor: Colors.orange,
      ));
      return;
    }

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _attachedImages.add(File(picked.path)));
    }
  }

  Future<String?> uploadImageToSupabase(File imageFile) async {
    final supabase = Supabase.instance.client;
    final String fileName =
        'support_ticket_${DateTime.now().millisecondsSinceEpoch}.jpg';

    try {
      final prefs = await SharedPreferences.getInstance();
      final userID = prefs.getString('userID');
      if (userID == null) throw Exception("User not logged in.");

      // Compress image
      final img.Image? originalImage =
          img.decodeImage(await imageFile.readAsBytes());
      if (originalImage == null) throw Exception("Failed to decode image.");

      final img.Image compressedImage =
          img.copyResize(originalImage, width: 800);
      final compressedBytes = img.encodeJpg(compressedImage, quality: 85);

      final response = await supabase.storage
          .from('support-ticket-images')
          .uploadBinary(
            fileName,
            compressedBytes,
            fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
          );

      if (response.isEmpty) throw Exception("Upload failed.");

      return supabase.storage
          .from('support-ticket-images')
          .getPublicUrl(fileName);
    } catch (e) {
      print("Error: $e");
      return null;
    }
  }

  Future<void> _submitTicket() async {
    final isEnglish =
        Provider.of<LanguageProvider>(context, listen: false).isEnglish;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final now = DateTime.now();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userID = prefs.getString('userID');
      if (userID == null) throw Exception("User not logged in.");

      await Supabase.instance.client
          .rpc('set_user_id', params: {'user_id': userID});

      List<String> imageUrls = [];
      for (final file in _attachedImages) {
        final url = await uploadImageToSupabase(file);
        if (url != null) imageUrls.add(url);
      }

      final insertResponse =
          await Supabase.instance.client.from('support_ticket').insert({
        'full_name': _nameController.text.trim(),
        'region': _regionController.text.trim(),
        'subject': _subjectController.text.trim(),
        'description': _descriptionController.text.trim(),
        'imagesURL': imageUrls.isEmpty ? null : imageUrls,
        'created_at': now.toIso8601String(),
        'userid': userID,
        'status': 'pending',
      }).select();

      if (insertResponse.isEmpty) throw Exception('Failed to insert ticket.');

      // Fetch the user's email from 'user_management' table
      final userResponse = await Supabase.instance.client
          .from('user_management')
          .select('email')
          .eq('userID', userID)
          .single();

      if (userResponse == null)
        throw Exception("User not found in user_management.");

      final userEmail = userResponse['email'];

      // Add Activity Log entry for the ticket submission
      await Supabase.instance.client.from('activity_log').insert({
        'act_userid': userID,
        'email': userEmail, // Use the fetched email
        'action': 'Submitted a support ticket',
        'created_at': now.toIso8601String(),
      });

      final formatted =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} "
          "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";

      final noteMsg = isEnglish
          ? "Your support ticket has been sent to the admin panel. [$formatted]"
          : "Naipasa na ang iyong ticket sa admin panel. [$formatted]";
      Provider.of<NotificationProvider>(context, listen: false).addNotification(
          message: noteMsg, dateTimeMillis: now.millisecondsSinceEpoch);

      // Clear all fields (hints will reappear for empty controllers)
      _nameController.clear();
      _regionController.clear();
      _subjectController.clear();
      _descriptionController.clear();
      setState(() => _attachedImages.clear());

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isEnglish
            ? "Ticket Submitted. We will address your concern shortly."
            : "Naipasa na ang ticket. Aayusin namin agad ang iyong concern."),
      ));
    } catch (e) {
      print("Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(isEnglish
            ? "An error occurred while submitting your ticket."
            : "Nagkaroon ng error sa pagpasa ng iyong ticket."),
      ));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildLabel(String text, Color color) {
    return Text(text,
        style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: color));
  }

  Widget _buildInput(TextEditingController controller, bool isDarkMode,
      {String? hint, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
      maxLines: maxLines,
      validator: (value) =>
          value == null || value.isEmpty ? "Required field" : null,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: isDarkMode ? Colors.grey[800] : Colors.grey[200],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = Provider.of<LanguageProvider>(context).isEnglish;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black;
    final bgColor = isDarkMode ? Colors.grey[900] : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildChatMessage(),
                      Text(
                        isEnglish
                            ? "If CoPartner didn't resolve your concern or you need personal IT assistance, file a Support Ticket below."
                            : "Kung hindi nalutas ni CoPartner ang iyong concern o kailangan mo ng personal na tulong ng IT, mag-file ng Support Ticket sa ibaba.",
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            color: textColor),
                      ),
                      const SizedBox(height: 24),

                      // Full Name
                      _buildLabel(isEnglish ? "Full Name" : "Buong Pangalan",
                          textColor),
                      _buildInput(
                        _nameController,
                        isDarkMode,
                        hint: isEnglish
                            ? "e.g., Juan dela Cruz"
                            : "Halimbawa: Juan dela Cruz",
                      ),
                      const SizedBox(height: 16),

                      // Region
                      _buildLabel(isEnglish ? "Region" : "Rehiyon", textColor),
                      _buildInput(
                        _regionController,
                        isDarkMode,
                        hint: isEnglish
                            ? "e.g., PRO CAR (Cordillera Administrative Region)"
                            : "Halimbawa: PRO CAR (Cordillera Administrative Region)",
                      ),
                      const SizedBox(height: 16),

                      // Subject (with hint)
                      _buildLabel(isEnglish ? "Subject" : "Subject", textColor),
                      _buildInput(
                        _subjectController,
                        isDarkMode,
                        hint: isEnglish
                            ? "e.g., Login Issue"
                            : "e.g., Isyu sa Pag-login",
                      ),
                      const SizedBox(height: 16),

                      // Description (with hint)
                      _buildLabel(
                          isEnglish ? "Description" : "Deskripsyon", textColor),
                      _buildInput(
                        _descriptionController,
                        isDarkMode,
                        hint: isEnglish
                            ? "Describe your issue in detail"
                            : "Ilarawan nang detalyado ang iyong isyu",
                        maxLines: 4,
                      ),
                      const SizedBox(height: 16),

                      // Attach Images
                      Center(
                        child: GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: isDarkMode ? Colors.grey[700]! : Colors.grey[300]!,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 40,
                                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  isEnglish ? "Pick an Image" : "Pumili ng Imahe",
                                  style: TextStyle(
                                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                                    fontSize: 13,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                                if (_attachedImages.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  const Divider(),
                                  const SizedBox(height: 8),
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: _attachedImages.length,
                                    itemBuilder: (context, index) {
                                      final image = _attachedImages[index];
                                      return Container(
                                        margin: const EdgeInsets.only(bottom: 8),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.image,
                                              size: 20,
                                              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                image.path.split('/').last,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isDarkMode ? Colors.grey[300] : Colors.grey[800],
                                                  fontFamily: 'Poppins',
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                Icons.close,
                                                size: 18,
                                                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                                              ),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(),
                                              onPressed: () => setState(() => _attachedImages.removeAt(index)),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Submit
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _submitTicket,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A237E), // Deep Blue
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 24),
                          ),
                          child: Text(
                            isEnglish ? "Submit Ticket" : "I-submit ang Ticket",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Poppins',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
