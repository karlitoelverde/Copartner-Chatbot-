// lib/modules/settings/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:copartner/services/language_provider.dart';
import 'package:copartner/services/theme_provider.dart';
import 'package:copartner/modules/home/home_screen.dart';
import 'package:copartner/modules/chat-module/support_ticket.dart';
import 'package:copartner/modules/chat-module/pdf_screen.dart';
import 'package:copartner/modules/language_settings/language_settings_screen.dart';
import 'package:copartner/modules/appearance/appearance_settings_screen.dart';
import 'package:copartner/modules/faqs/faq_screen.dart';
import 'package:copartner/modules/about_us/aboutus_screen.dart';
import 'package:copartner/modules/login/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _selectedIndex = 3;
  String? email = 'Loading...';
  String? _selectedAvatar;
  final String _defaultAvatar = 'assets/images/avatar1.png';
  final List<String> _avatarOptions = [
    'assets/images/avatar1.png',
    'assets/images/avatar2.png',
    'assets/images/avatar3.png',
    'assets/images/avatar4.png',
    'assets/images/avatar5.png',
  ];

  @override
  void initState() {
    super.initState();
    _getUserEmail();
    _loadSelectedAvatar();
  }

  Future<void> _getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final userID = prefs.getString('userID');
    if (userID != null) {
      try {
        final resp = await Supabase.instance.client
            .from('user_management')
            .select('email')
            .eq('userID', userID)
            .eq('status', 'Accepted')
            .maybeSingle();
        if (mounted) {
          setState(() {
            email = (resp != null && resp['email'] != null)
                ? resp['email'] as String
                : 'Unknown';
          });
        }
      } catch (_) {
        if (mounted) setState(() => email = 'Unknown');
      }
    } else {
      if (mounted) setState(() => email = 'Unknown');
    }
  }

  Future<void> _loadSelectedAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    final avatar = prefs.getString('selectedAvatar');
    if (mounted && avatar != null) {
      setState(() => _selectedAvatar = avatar);
    }
  }

  Future<void> _saveSelectedAvatar(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedAvatar', path);
    if (mounted) setState(() => _selectedAvatar = path);
  }

  void _onNavTap(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
    late final Widget screen;
    switch (index) {
      case 0:
        screen = const HomeScreen();
        break;
      case 1:
        screen = const SupportTicketScreen();
        break;
      case 2:
        screen = const PDFScreen();
        break;
      default:
        return;
    }
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, animation, __, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.ease;
          final tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }

  Future<void> _showAvatarPicker() async {
    String? tempSelection = _selectedAvatar ?? _defaultAvatar;
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Choose Avatar'),
            content: SingleChildScrollView(
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _avatarOptions.map((path) {
                  final isSelected = path == tempSelection;
                  return GestureDetector(
                    onTap: () => setStateDialog(() => tempSelection = path),
                    child: CircleAvatar(
                      radius: 30,
                      backgroundImage: AssetImage(path),
                      child: isSelected
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  _saveSelectedAvatar(tempSelection!);
                  Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = context.watch<LanguageProvider>().isEnglish;
    final isDarkMode = context.watch<ThemeProvider>().isDarkMode;

    final bgColor = isDarkMode ? Colors.grey[900]! : Colors.white;
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final iconColor = isDarkMode ? Colors.white70 : Colors.black87;
    final inactiveColor = isDarkMode ? Colors.white70 : Colors.grey;

    final settingsTitle = isEnglish ? 'Settings' : 'Mga Setting';
    final languageText = isEnglish ? 'Language' : 'Wika';
    final appearanceText = isEnglish ? 'Appearance' : 'Hitsura';
    final aboutText = isEnglish ? 'About Us' : 'Tungkol Sa Amin';
    const faqsText = 'FAQs';
    final logoutText = isEnglish ? 'Logout' : 'Mag-logout';

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // -- PROFILE HEADER --
              Container(
                decoration: BoxDecoration(
                  color:
                      isDarkMode ? Colors.grey[800] : const Color(0xFFF6F6F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _showAvatarPicker,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: isDarkMode
                                ? Colors.grey[700]
                                : const Color(0xFFD1D1D1),
                            backgroundImage: AssetImage(
                              _selectedAvatar ?? _defaultAvatar,
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color:
                                  isDarkMode ? Colors.grey[600] : Colors.white,
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(2),
                            child: const Icon(Icons.edit,
                                size: 16, color: Colors.blue),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profile',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Poppins',
                            color: textColor,
                          ),
                        ),
                        Text(
                          email ?? 'Unknown',
                          style: TextStyle(
                            fontSize: 16,
                            fontFamily: 'Poppins',
                            color: inactiveColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              Text(
                settingsTitle,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Poppins',
                  color: textColor,
                ),
              ),
              const SizedBox(height: 10),

              // -- SETTINGS LIST --
              ListTile(
                leading: Icon(Icons.language, color: iconColor),
                title: Text(languageText,
                    style: TextStyle(
                        fontFamily: 'Poppins', fontSize: 16, color: textColor)),
                trailing:
                    Icon(Icons.arrow_forward_ios, size: 16, color: iconColor),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const LanguageSettingsScreen()),
                ),
              ),
              ListTile(
                leading: Icon(Icons.brush, color: iconColor),
                title: Text(appearanceText,
                    style: TextStyle(
                        fontFamily: 'Poppins', fontSize: 16, color: textColor)),
                trailing:
                    Icon(Icons.arrow_forward_ios, size: 16, color: iconColor),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AppearanceSettingsScreen()),
                ),
              ),
              ListTile(
                leading: Icon(Icons.info, color: iconColor),
                title: Text(aboutText,
                    style: TextStyle(
                        fontFamily: 'Poppins', fontSize: 16, color: textColor)),
                trailing:
                    Icon(Icons.arrow_forward_ios, size: 16, color: iconColor),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutUsScreen()),
                ),
              ),
              ListTile(
                leading: Icon(Icons.help, color: iconColor),
                title: Text(faqsText,
                    style: TextStyle(
                        fontFamily: 'Poppins', fontSize: 16, color: textColor)),
                trailing:
                    Icon(Icons.arrow_forward_ios, size: 16, color: iconColor),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FAQScreen()),
                ),
              ),

              // -- LOGOUT --
              ListTile(
                leading:
                    Icon(Icons.logout, color: Colors.red.shade600, size: 28),
                title: Text(logoutText,
                    style: TextStyle(
                        color: Colors.red.shade600,
                        fontFamily: 'Poppins',
                        fontSize: 16)),
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  // Remove only userID, keep selectedAvatar
                  await prefs.remove('userID');
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
