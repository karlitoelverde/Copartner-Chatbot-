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
    final TextEditingController confirmPasswordController =
        TextEditingController();
    bool obscureNewPassword = true;
    bool obscureConfirmPassword = true;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Reset Password'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: emailController,
                    decoration: const InputDecoration(
                      labelText: 'Enter your email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    final email = emailController.text.trim();
                    if (email.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Please enter your email')),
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
                                title: const Text('Set New Password'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextField(
                                      controller: newPasswordController,
                                      obscureText: obscureNewPassword,
                                      decoration: InputDecoration(
                                        labelText: 'New Password',
                                        border: const OutlineInputBorder(),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            obscureNewPassword
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                          ),
                                          onPressed: () => setState(() {
                                            obscureNewPassword =
                                                !obscureNewPassword;
                                          }),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: confirmPasswordController,
                                      obscureText: obscureConfirmPassword,
                                      decoration: InputDecoration(
                                        labelText: 'Confirm Password',
                                        border: const OutlineInputBorder(),
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            obscureConfirmPassword
                                                ? Icons.visibility_off
                                                : Icons.visibility,
                                          ),
                                          onPressed: () => setState(() {
                                            obscureConfirmPassword =
                                                !obscureConfirmPassword;
                                          }),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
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
                                    child: const Text('Update Password'),
                                  ),
                                ],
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
                  child: const Text('Verify'),
                ),
              ],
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
    final double fieldWidth = MediaQuery.of(context).size.width * 0.75;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Image.asset(
                  'assets/images/copartner-withname.png',
                  width: 160,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/copartner-pnp-logo.png',
                      width: 50,
                    ),
                    const SizedBox(width: 20),
                    Image.asset(
                      'assets/images/copartner-pnp-dl-logo.png',
                      width: 70,
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Text(
                  loginTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: "Poppins",
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  loginSubtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    fontFamily: "Poppins",
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: fieldWidth,
                  child: TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: emailLabel,
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: fieldWidth,
                  child: TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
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
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _showForgotPasswordDialog,
                    child: const Text(
                      'Forgot Password?',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.blueAccent,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(fieldWidth, 45),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : Text(loginButtonText),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginRegScreen()),
                    );
                  },
                  child: const Text(
                    "New User? Register Account Here",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blueAccent,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _showDataPrivacyActPopup,
                  child: const Text(
                    "View Data Privacy",
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                      decoration: TextDecoration.underline,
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
