import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
// Import Config dan Halaman lain;
import '../register/register.dart';
import '../screen/homepage.dart';
import '../service/api_config.dart';
class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}
class _LoginState extends State<Login> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Email dan Password harus diisi!")),
      );
      return;
    }
    setState(() { _isLoading = true; });

// --- MENGGUNAKAN API CONFIG ---
    final String url = '${ApiConfig.baseUrl}/auth/login';

    print("Login URL: $url");

    try {
      // Body Request
      final Map<String, dynamic> requestBody = {
        'email': _emailController.text,
        'password': _passwordController.text,
        'is_mobile': true, // Parameter tambahan sesuai request
      };

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      print("Status Code: ${response.statusCode}");
      print("Response: ${response.body}");

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        // Cek jika backend mengirim status 200 di dalam body
        if (body['status'] == 200 || body['status'] == 'success') {
          final data = body['data'];
          final user = data['user'];

          // Simpan Data ke SharedPreferences
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', data['token']);
          await prefs.setInt('userId', user['id']);
          await prefs.setString('email', user['email']);
          await prefs.setString('fullName', user['full_name']);
          await prefs.setString('role', user['role']);
          await prefs.setBool('isLoggedIn', true);

          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const HomePage()),
                  (route) => false,
            );
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Selamat datang, ${user['full_name']}!")),
            );
          }
        } else {
          throw Exception(body['message'] ?? "Login gagal.");
        }
      } else {
        // Handle error status code (400, 401, 500)
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['message'] ?? "Login gagal. Cek kredensial.");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: ${e.toString().replaceAll('Exception: ', '')}")),
        );
      }
    } finally {
      if (mounted) {
        setState(() { _isLoading = false; });
      }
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
    const backgroundColor = Color(0xFFD67B89);
    const cardColor = Colors.white;
    const buttonColor = Color(0xFFD44D6F);
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.all(30),
            padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 25),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/navigasi/logo login.png', height: 120),
                const SizedBox(height: 20),
                const Text('Masuk', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 25),

                // Input Email
                _buildTextField(_emailController, 'Email', false, backgroundColor),
                const SizedBox(height: 15),

                // Input Password
                _buildTextField(_passwordController, 'Password', true, backgroundColor),
                const SizedBox(height: 25),

                // Tombol Sign In
                GestureDetector(
                  onTap: _isLoading ? null : _handleLogin,
                  child: Container(
                    width: double.infinity,
                    height: 55,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                        colors: [buttonColor, Color(0xFFD76C7A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Sign In', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(height: 25),

                // Link ke Register
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account? "),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const Register())),
                      child: const Text('Sign Up', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                const Text('© AmemAware', style: TextStyle(color: Colors.grey)),
              ],
            ),
          ),
        ),
      ),
    );
  }
// Helper widget agar kode lebih rapi
  Widget _buildTextField(TextEditingController controller, String hint, bool isObscure, Color borderColor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.pink[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}
