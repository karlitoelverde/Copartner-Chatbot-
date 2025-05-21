// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

// Your imports
import 'package:copartner/modules/set password/set_password.dart';
import 'package:copartner/modules/login/login_screen.dart';
import 'package:copartner/modules/splash/splash_screen.dart';
import 'package:copartner/modules/get_started/get_started_screen.dart';
import 'package:copartner/modules/chat-module/chat_screen.dart';
import 'package:copartner/modules/inactivity_wrapper.dart';

import 'package:copartner/services/language_provider.dart';
import 'package:copartner/services/theme_provider.dart';
import 'package:copartner/services/notification_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://mezfgbopoiyqniykkmnl.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1lemZnYm9wb2l5cW5peWtrbW5sIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NDUyMjI3NzcsImV4cCI6MjA2MDc5ODc3N30.sX6vXhWZUQ0QTT5TrJI-XrWGUvyKOy7WyNdNzTPHamk',
  );

  // Initialize image_picker
  final imagePicker = ImagePicker();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lightTheme = ThemeData(
      brightness: Brightness.light,
      primarySwatch: Colors.blue,
      scaffoldBackgroundColor: Colors.white,
    );
    final darkTheme = ThemeData(
      brightness: Brightness.dark,
      primarySwatch: Colors.blueGrey,
      scaffoldBackgroundColor: Colors.grey[900],
    );

    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'CoPartner',
          theme: themeProvider.isDarkMode ? darkTheme : lightTheme,
          onGenerateRoute: (settings) {
            final uri = Uri.parse(settings.name ?? '');
            if (uri.path == '/set-password' &&
                uri.queryParameters['token'] != null) {
              final token = uri.queryParameters['token']!;
              return MaterialPageRoute(
                builder: (_) => SetPasswordScreen(token: token),
                settings: settings,
              );
            }
            return null;
          },
          home: const AuthWrapper(),
        );
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool? hasSeenGetStarted;
  bool _showSplash = true;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await Future.delayed(const Duration(seconds: 2));
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('hasSeenGetStarted') ?? false;
    setState(() {
      hasSeenGetStarted = seen;
      _showSplash = false;
      _isInitialized = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash || !_isInitialized) {
      return const SplashScreen();
    }

    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }

        final session = Supabase.instance.client.auth.currentSession;
        if (session != null) {
          // USER IS LOGGED IN → wrap the Chat flow in inactivity detector
          return InactivityWrapper(
            child: const ChatScreen(),
            timeoutDuration: const Duration(minutes: 5),
          );
        }

        // NOT LOGGED IN
        if (hasSeenGetStarted == false) {
          return const GetStartedScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
