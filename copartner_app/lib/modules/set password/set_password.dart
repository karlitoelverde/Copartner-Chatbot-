import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bcrypt/bcrypt.dart';

class SetPasswordScreen extends StatefulWidget {
  final String token;
  const SetPasswordScreen({Key? key, required this.token}) : super(key: key);

  @override
  State<SetPasswordScreen> createState() => _SetPasswordScreenState();
}

class _SetPasswordScreenState extends State<SetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = true;
  String? _userID;
  bool _tokenValid = false;

  @override
  void initState() {
    super.initState();
    _verifyToken();
  }

  Future<void> _verifyToken() async {
    final supabase = Supabase.instance.client;

    final response = await supabase
        .from('password_setup_token')
        .select()
        .eq('token', widget.token)
        .single();

    if (response == null || response['expires_at'] == null) {
      setState(() {
        _isLoading = false;
        _tokenValid = false;
      });
      return;
    }

    final expiry = DateTime.parse(response['expires_at']);
    if (expiry.isBefore(DateTime.now())) {
      setState(() {
        _isLoading = false;
        _tokenValid = false;
      });
      return;
    }

    setState(() {
      _userID = response['user_id'];
      _tokenValid = true;
      _isLoading = false;
    });
  }

  Future<void> _submitPassword() async {
    if (!_formKey.currentState!.validate()) return;

    final password = _passwordController.text.trim();
    final hashedPassword = BCrypt.hashpw(password, BCrypt.gensalt());

    final supabase = Supabase.instance.client;

    try {
      // Update password in user_management
      await supabase
          .from('user_management')
          .update({'password': hashedPassword})
          .eq('userID', _userID!);
      // Delete token to prevent reuse
      await supabase
          .from('password_setup_token')
          .delete()
          .eq('token', widget.token);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("✅ Password successfully set! You may now log in.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Failed to set password.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (!_tokenValid) return const Scaffold(body: Center(child: Text('❌ Invalid or expired link.')));

    return Scaffold(
      appBar: AppBar(title: const Text('Set Your Password')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const Text("Create a password for your account:"),
              const SizedBox(height: 20),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'New Password'),
                validator: (value) =>
                    value == null || value.length < 12 ? 'Password must be at least 12 characters' : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitPassword,
                child: const Text("Save Password"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
