import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:copartner/modules/home/home_screen.dart';
import 'package:copartner/services/language_provider.dart';
import 'login_reg_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<Map<String, dynamic>?> _getUser(String email) async {
    final response = await Supabase.instance.client
        .from('user_management')
        .select()
        .eq('email', email)
        .maybeSingle();
    return response;
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email and password.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userData = await _getUser(email);

      if (userData == null) {
        Fluttertoast.showToast(msg: 'Account not found.');
        setState(() => _isLoading = false);
        return;
      }

      final storedPassword = userData['password'] as String;
      final status = userData['status'] as String;
      final userID = userData['userID'] as String;

      if (status != 'Accepted') {
        Fluttertoast.showToast(msg: 'Access not yet approved.');
        setState(() => _isLoading = false);
        return;
      }

      if (!BCrypt.checkpw(password, storedPassword)) {
        Fluttertoast.showToast(msg: 'Incorrect password.');
        setState(() => _isLoading = false);
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userID', userID);


      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } catch (e) {
      debugPrint('Login error: $e');
      Fluttertoast.showToast(msg: 'Login failed. Please try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showForgotPasswordDialog() {
    final TextEditingController emailController = TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController = TextEditingController();
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              contentPadding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              content: Container(
                width: 400, // Make dialog wider
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: const BoxDecoration(
                        color: Color(0xFF1A237E),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(8),
                          topRight: Radius.circular(8),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 24),
                            child: Text(
                              'Reset Password',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Please enter your email to verify your account',
                            style: TextStyle(
                              fontSize: 14,
                              fontFamily: 'Poppins',
                              color: Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: emailController,
                            decoration: InputDecoration(
                              labelText: 'Email Address',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: Icon(Icons.email),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () async {
                                final email = emailController.text.trim();
                                if (email.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Please enter your email')),
                                  );
                                  return;
                                }

                                try {
                                  final userData = await _getUser(email);
                                  if (userData == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Account not found')),
                                    );
                                    return;
                                  }

                                  // Show password reset dialog
                                  Navigator.pop(context);
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      return StatefulBuilder(
                                        builder: (context, setState) {
                                          return AlertDialog(
                                            contentPadding: EdgeInsets.zero,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            content: Container(
                                              width: 400,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                                children: [
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(vertical: 15),
                                                    decoration: const BoxDecoration(
                                                      color: Color(0xFF1A237E),
                                                      borderRadius: BorderRadius.only(
                                                        topLeft: Radius.circular(8),
                                                        topRight: Radius.circular(8),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Padding(
                                                          padding: const EdgeInsets.only(left: 24),
                                                          child: Text(
                                                            'Set New Password',
                                                            style: TextStyle(
                                                              color: Colors.white,
                                                              fontSize: 18,
                                                              fontWeight: FontWeight.bold,
                                                              fontFamily: 'Poppins',
                                                            ),
                                                          ),
                                                        ),
                                                        IconButton(
                                                          icon: Icon(Icons.close, color: Colors.white),
                                                          onPressed: () => Navigator.pop(context),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Padding(
                                                    padding: const EdgeInsets.all(24),
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          'Please enter your new password',
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            fontFamily: 'Poppins',
                                                            color: Colors.grey[700],
                                                          ),
                                                        ),
                                                        const SizedBox(height: 16),
                                                        TextField(
                                                          controller: newPasswordController,
                                                          obscureText: obscureNewPassword,
                                                          decoration: InputDecoration(
                                                            labelText: 'New Password',
                                                            border: OutlineInputBorder(
                                                              borderRadius: BorderRadius.circular(8),
                                                            ),
                                                            prefixIcon: Icon(Icons.lock),
                                                            suffixIcon: IconButton(
                                                              icon: Icon(
                                                                obscureNewPassword ? Icons.visibility_off : Icons.visibility,
                                                              ),
                                                              onPressed: () => setState(() {
                                                                obscureNewPassword = !obscureNewPassword;
                                                              }),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(height: 16),
                                                        TextField(
                                                          controller: confirmPasswordController,
                                                          obscureText: obscureConfirmPassword,
                                                          decoration: InputDecoration(
                                                            labelText: 'Confirm Password',
                                                            border: OutlineInputBorder(
                                                              borderRadius: BorderRadius.circular(8),
                                                            ),
                                                            prefixIcon: Icon(Icons.lock),
                                                            suffixIcon: IconButton(
                                                              icon: Icon(
                                                                obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                                                              ),
                                                              onPressed: () => setState(() {
                                                                obscureConfirmPassword = !obscureConfirmPassword;
                                                              }),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(height: 24),
                                                        SizedBox(
                                                          width: double.infinity,
                                                          child: ElevatedButton(
                                                            style: ElevatedButton.styleFrom(
                                                              backgroundColor: Color(0xFF1A237E),
                                                              shape: RoundedRectangleBorder(
                                                                borderRadius: BorderRadius.circular(8),
                                                              ),
                                                              padding: EdgeInsets.symmetric(vertical: 12),
                                                            ),
                                                            onPressed: () async {
                                                              final newPassword =
                                                                  newPasswordController.text.trim();
                                                              final confirmPassword =
                                                                  confirmPasswordController.text.trim();

                                                              if (newPassword.isEmpty ||
                                                                  confirmPassword.isEmpty) {
                                                                ScaffoldMessenger.of(context)
                                                                    .showSnackBar(
                                                                  const SnackBar(
                                                                      content: Text(
                                                                          'Please fill in all fields')),
                                                                );
                                                                return;
                                                              }

                                                              if (newPassword != confirmPassword) {
                                                                ScaffoldMessenger.of(context)
                                                                    .showSnackBar(
                                                                  const SnackBar(
                                                                      content: Text(
                                                                          'Passwords do not match')),
                                                                );
                                                                return;
                                                              }

                                                              final passwordRegex = RegExp(
                                                                r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[\W_]).{12,}$',
                                                              );

                                                              if (!passwordRegex
                                                                  .hasMatch(newPassword)) {
                                                                ScaffoldMessenger.of(context)
                                                                    .showSnackBar(
                                                                  const SnackBar(
                                                                    content: Text(
                                                                      'Password must be at least 12 characters and include uppercase, lowercase, number, and special character.',
                                                                    ),
                                                                  ),
                                                                );
                                                                return;
                                                              }

                                                              try {
                                                                final hashedPassword = BCrypt.hashpw(
                                                                    newPassword, BCrypt.gensalt());
                                                                await Supabase.instance.client
                                                                    .from('user_management')
                                                                    .update({
                                                                  'password': hashedPassword
                                                                }).eq('email', email);

                                                                // Get user info to log activity
                                                                final updatedUser =
                                                                    await _getUser(email);
                                                                final userID = updatedUser?['userID'];

                                                                // Insert activity log
                                                                if (userID != null) {
                                                                  await Supabase.instance.client
                                                                      .from('activity_log')
                                                                      .insert({
                                                                    'act_userid': userID,
                                                                    'email': email,
                                                                    'action': 'User reset password',
                                                                  });
                                                                }

                                                                Navigator.pop(context);
                                                                ScaffoldMessenger.of(context)
                                                                    .showSnackBar(
                                                                  const SnackBar(
                                                                      content: Text(
                                                                          'Password updated successfully')),
                                                                );
                                                              } catch (e) {
                                                                ScaffoldMessenger.of(context)
                                                                    .showSnackBar(
                                                                  SnackBar(
                                                                      content: Text(
                                                                          'Failed to update password: $e')),
                                                                );
                                                              }
                                                            },
                                                            child: Text(
                                                              'Update Password',
                                                              style: TextStyle(
                                                                fontSize: 16,
                                                                fontFamily: 'Poppins',
                                                                color: Colors.white
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF1A237E),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: Text(
                                'Verify',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontFamily: 'Poppins',
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDataPrivacyActPopup() async {
    try {
      final storage = Supabase.instance.client.storage;

      // Attempt to download the image
      final response = await storage
          .from('pnp-data-privacy-act')
          .download('PNP Data Privacy Act.jpeg');

      // Check if the response is successful
      if (response == null || response.isEmpty) {
        Fluttertoast.showToast(msg: 'Failed to load the privacy image.');
        return;
      }

      // Create the image widget from the downloaded data (Uint8List)
      final image = Image.memory(response);

      // Show the Data Privacy popup with the image
      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: Colors.white,
            title: const Text(
              'Data Privacy Notice',
              style: TextStyle(color: Color(0xFF2F3296)),
            ),
            content: SingleChildScrollView(
              child: Column(
                children: [
                  image, // Display the fetched image
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Close',
                  style: TextStyle(color: Color(0xFF2F3296)),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      Fluttertoast.showToast(msg: 'Error fetching image: $e');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEnglish = context.watch<LanguageProvider>().isEnglish;
    final loginTitle = isEnglish ? 'Welcome!' : 'Mabuhay!';
    final loginSubtitle = isEnglish
        ? 'Please sign in with your LDIMS account'
        : 'Mag-sign in gamit ang iyong account sa LDIMS';
    final emailLabel = 'Email Address';
    final passwordLabel = 'Password';
    final loginButtonText = 'LOG IN';

    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true, // Allow body to resize when keyboard appears
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Calculate responsive dimensions
            final maxWidth = constraints.maxWidth;
            final maxHeight = constraints.maxHeight;
            final isSmallScreen = maxHeight < 600;
            
            // Calculate responsive sizes
            final logoWidth = maxWidth * (isSmallScreen ? 0.3 : 0.35);
            final fieldWidth = maxWidth * 0.85;
            final smallLogoWidth = maxWidth * (isSmallScreen ? 0.15 : 0.18);
            final spacing = isSmallScreen ? 8.0 : 16.0;
            
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: maxWidth * 0.05,
                  right: maxWidth * 0.05,
                  top: maxHeight * 0.02,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24, // Add extra padding for keyboard
                ),
                child: Container(
                  constraints: BoxConstraints(maxWidth: 450), // Limit maximum width
                  width: fieldWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Image.asset(
                            'assets/images/copartner-withname.png',
                            width: logoWidth,
                          ),
                          SizedBox(height: spacing),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/copartner-pnp-logo.png',
                                width: smallLogoWidth,
                              ),
                              SizedBox(width: spacing),
                              Image.asset(
                                'assets/images/copartner-pnp-dl-logo.png',
                                width: smallLogoWidth * 1.4,
                              ),
                            ],
                          ),
                        ],
                      ),
                      SizedBox(height: spacing),
                      Column(
                        children: [
                          Text(
                            loginTitle,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 16 : 18,
                              fontWeight: FontWeight.bold,
                              fontFamily: "Poppins",
                            ),
                          ),
                          SizedBox(height: spacing * 0.3),
                          Text(
                            loginSubtitle,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 11 : 12,
                              fontFamily: "Poppins",
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                      SizedBox(height: 25),
                      Column(
                        children: [
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: TextStyle(fontSize: isSmallScreen ? 13 : 14),
                            decoration: InputDecoration(
                              labelText: emailLabel,
                              prefixIcon: const Icon(Icons.email),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                vertical: isSmallScreen ? 12 : 16,
                                horizontal: 12,
                              ),
                            ),
                          ),
                          SizedBox(height: spacing * 0.8),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            style: TextStyle(fontSize: isSmallScreen ? 13 : 14),
                            decoration: InputDecoration(
                              labelText: passwordLabel,
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                vertical: isSmallScreen ? 12 : 16,
                                horizontal: 12,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showForgotPasswordDialog,
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  vertical: isSmallScreen ? 4 : 6,
                                ),
                              ),
                              child: Text(
                                'Forgot Password?',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 11 : 12,
                                  color: Color(0xFF1A237E),
                                  decoration: TextDecoration.underline,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: spacing),
                      Column(
                        children: [
                          ElevatedButton(
                            onPressed: _isLoading ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF1A237E),
                              minimumSize: Size(double.infinity, isSmallScreen ? 35 : 40),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isLoading
                                ? SizedBox(
                                    height: isSmallScreen ? 16 : 20,
                                    width: isSmallScreen ? 16 : 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: isSmallScreen ? 2 : 3,
                                    ),
                                  )
                                : Text(
                                    loginButtonText,
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 13 : 14,
                                      fontFamily: 'Poppins',
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                          SizedBox(height: spacing * 0.5),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const LoginRegScreen()),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: spacing * 0.25,
                                    vertical: isSmallScreen ? 2 : 4,
                                  ),
                                ),
                                child: Text(
                                  'New User? Register Account Here',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 10 : 11,
                                    color: Color(0xFF1A237E),
                                    decoration: TextDecoration.underline,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                              Text(
                                ' • ',
                                style: TextStyle(
                                  color: Color(0xFF1A237E),
                                  fontSize: isSmallScreen ? 10 : 11,
                                ),
                              ),
                              TextButton(
                                onPressed: _showDataPrivacyActPopup,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: spacing * 0.25,
                                    vertical: isSmallScreen ? 2 : 4,
                                  ),
                                ),
                                child: Text(
                                  'View Data Privacy',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 10 : 11,
                                    color: Color(0xFF1A237E),
                                    decoration: TextDecoration.underline,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
