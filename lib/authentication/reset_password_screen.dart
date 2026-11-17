import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/api_config.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String uid;
  final String token;

  const ResetPasswordScreen({
    super.key,
    required this.uid,
    required this.token,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  Future<void> _attemptReset() async {
    final newPass = _newPasswordController.text.trim();
    final confirmPass = _confirmPasswordController.text.trim();

    if (newPass.isEmpty || confirmPass.isEmpty) {
      _showSnack("Please fill in both password fields", isError: true);
      return;
    }
    if (newPass != confirmPass) {
      _showSnack("Passwords do not match!", isError: true);
      return;
    }
    if (newPass.length < 8) {
      _showSnack("Password must be at least 8 characters long", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = ApiConfig.auth('/api/auth/reset-password/${widget.uid}/${widget.token}/');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'new_password': newPass}),
      );

      if (response.statusCode == 200) {
        _showSnack("Password reset successfully! Please log in.");
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        ); 
      } else {
        final errorData = jsonDecode(response.body);
        String errorMsg = "Failed to reset password.";
        if (errorData is Map && errorData.containsKey('non_field_errors')) {
          errorMsg = errorData['non_field_errors'][0]; 
        }
        _showSnack(errorMsg, isError: true);
      }
    } catch (e) {
      _showSnack("Network error. Is the Django server running?", isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1A0A2E), Color.fromARGB(255, 40, 24, 85), Color(0xFF1A0A2E)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_ios, color: Colors.white)),
                const SizedBox(height: 20),
                const Text("Create New Password", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                const Text("Your new password must be different from previously used passwords.", style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 40),
                
                const Text("New Password", style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 10),
                TextField(
                  controller: _newPasswordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(hintText: "Enter new password", hintStyle: const TextStyle(color: Colors.white54), filled: true, fillColor: const Color(0xFF12072A), prefixIcon: const Icon(Icons.lock, color: Colors.white), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                ),
                const SizedBox(height: 20),
                
                const Text("Confirm Password", style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(hintText: "Confirm new password", hintStyle: const TextStyle(color: Colors.white54), filled: true, fillColor: const Color(0xFF12072A), prefixIcon: const Icon(Icons.lock_outline, color: Colors.white), border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
                ),
                const SizedBox(height: 40),
                
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _attemptReset,
                    style: ElevatedButton.styleFrom(backgroundColor: _isLoading ? Colors.grey : const Color(0xFF8A3BFF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Reset Password", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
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