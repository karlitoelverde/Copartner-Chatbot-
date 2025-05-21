// lib/modules/home/home_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Inactivity detector
import 'package:copartner/modules/inactivity_wrapper.dart';

// Your providers and screens
import 'package:copartner/services/language_provider.dart';
import 'package:copartner/modules/chat-module/support_ticket.dart';
import 'package:copartner/modules/chat-module/pdf_screen.dart';
import 'package:copartner/modules/chat-module/chat_screen.dart';
import 'package:copartner/modules/settings/settings_screen.dart';
import 'package:copartner/modules/notification/notification_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool showBackButton;

  const HomeScreen({Key? key, this.showBackButton = false}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final _chatKey = GlobalKey<ChatScreenState>();
  final _pdfKey = GlobalKey<PDFScreenState>();

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      ChatScreen(key: _chatKey),
      const SupportTicketScreen(),
      PDFScreen(key: _pdfKey),
      const SettingsScreen(),
    ];
  }

  void _onNavTap(int index) {
    if (_selectedIndex != index) {
      setState(() => _selectedIndex = index);
    }
  }

  void _handleRefresh() {
    if (_selectedIndex == 0 && _chatKey.currentState != null) {
      _chatKey.currentState!.handleRefresh();
    } else if (_selectedIndex == 2 && _pdfKey.currentState != null) {
      _pdfKey.currentState!.loadFiles();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? Colors.blue.shade300 : Colors.blue.shade900;
    final inactive = isDark ? Colors.white70 : Colors.grey;

    // Only show the big "CO PARTNER" logo/title on tabs 0 and 3.
    final showTitle = _selectedIndex == 0 || _selectedIndex == 3;

    // Build your Scaffold as usual...
    final scaffold = Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBackButton,
        backgroundColor: isDark ? Colors.grey[850] : Colors.white,
        elevation: 0,
        title: showTitle
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    'CO',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Alumni Sans',
                      color: isDark
                          ? Colors.blue.shade300
                          : const Color(0xFF2F3296),
                    ),
                  ),
                  Text(
                    'PARTNER',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Alumni Sans',
                      color: isDark
                          ? Colors.red.shade300
                          : const Color(0xFFD62229),
                    ),
                  ),
                  const Spacer(),
                  if (_selectedIndex == 0) ...[
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _handleRefresh,
                    ),
                    IconButton(
                      icon: Icon(Icons.notifications,
                          color: isDark ? Colors.white : Colors.black),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const NotificationScreen()),
                      ),
                    ),
                  ],
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _selectedIndex == 0
                        ? context.watch<LanguageProvider>().isEnglish
                            ? 'Chat'
                            : 'Usapan'
                        : _selectedIndex == 1
                            ? 'Support Ticket'
                            : _selectedIndex == 2
                                ? 'Documents'
                                : 'Settings',
                    style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: 'Poppins',
                        fontSize: 18),
                  ),
                  if (_selectedIndex == 2) ...[
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _handleRefresh,
                      tooltip: 'Reload file list',
                    ),
                  ],
                ],
              ),
      ),
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[850] : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            _NavItem(
              icon: Icons.chat,
              label: 'Chat',
              active: _selectedIndex == 0,
              activeColor: primary,
              inactiveColor: inactive,
              onTap: () => _onNavTap(0),
            ),
            _NavItem(
              icon: Icons.support_agent,
              label: 'Ticket',
              active: _selectedIndex == 1,
              activeColor: primary,
              inactiveColor: inactive,
              onTap: () => _onNavTap(1),
            ),
            _NavItem(
              icon: Icons.picture_as_pdf,
              label: 'Files',
              active: _selectedIndex == 2,
              activeColor: primary,
              inactiveColor: inactive,
              onTap: () => _onNavTap(2),
            ),
            _NavItem(
              icon: Icons.settings,
              label: 'Settings',
              active: _selectedIndex == 3,
              activeColor: primary,
              inactiveColor: inactive,
              onTap: () => _onNavTap(3),
            ),
          ],
        ),
      ),
    );

    // Wrap the entire scaffold in the inactivity detector:
    return InactivityWrapper.wrap(
      scaffold,
      timeout: const Duration(minutes: 5),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 24, color: active ? activeColor : inactiveColor),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontFamily: 'Poppins',
                  color: active ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
