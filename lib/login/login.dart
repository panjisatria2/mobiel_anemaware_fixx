import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// --- IMPORT FIREBASE ---
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  bool _isLoading = false;
  bool _isPasswordVisible = false;

  // --- INSTANCE FIREBASE ---
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // --- FUNGSI PROSES RESPONSE DARI BACKEND ---
  Future<void> _processBackendResponse(Map<String, dynamic> body) async {
    // Debugging tambahan untuk melihat data user yang akan disimpan
    debugPrint("=== PROCESSING USER DATA ===");
    debugPrint("Data received: $body");

    final data = body['data'];
    final user = data['user'];

    // 1. Simpan Token
    await _secureStorage.write(key: 'auth_token', value: data['token']);

    // 2. Simpan USER ID ke Secure Storage
    await _secureStorage.write(key: 'user_id', value: user['id'].toString());

    // 3. Simpan ke SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', user['id']);
    await prefs.setString('email', user['email']);
    await prefs.setString('fullName', user['full_name']);

    if (user['role'] != null) {
      await prefs.setString('role', user['role']);
    }

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
          (_) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Selamat datang, ${user['full_name']}!"),
        backgroundColor: Colors.green,
      ),
    );
  }

  // --- FUNGSI LOGIN EMAIL BIASA ---
  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Email dan Password harus diisi!"), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);
    final String url = '${ApiConfig.baseUrl}/auth/login';

    debugPrint("Attempting Login to: $url"); // Cek URL
    debugPrint("Payload: ${jsonEncode({'email': email, 'password': '***', 'is_mobile': true})}");

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password, 'is_mobile': true}),
      );

      // --- TAMBAHAN PRINT RESPONSE (DEBUGGING) ---
      debugPrint("========================================");
      debugPrint("LOGIN MANUAL RESPONSE STATUS: ${response.statusCode}");
      debugPrint("LOGIN MANUAL RESPONSE BODY: ${response.body}");
      debugPrint("========================================");
      // ---------------------------------------------

      final body = jsonDecode(response.body);

      if (response.statusCode == 200 && (body['status'] == 200 || body['status'] == 'success')) {
        await _processBackendResponse(body);
      } else {
        throw Exception(body['message'] ?? "Login gagal");
      }
    } catch (e) {
      debugPrint("Error Login Manual: $e"); // Print Error di console
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- FUNGSI GOOGLE LOGIN ---
  Future<void> _handleGoogleLogin() async {
    setState(() => _isLoading = true);

    try {
      await _googleSignIn.signOut(); // Force Sign Out
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);
      final User? firebaseUser = userCredential.user;

      if (firebaseUser != null) {
        final String? idToken = await firebaseUser.getIdToken();

        // Debugging Token Firebase
        debugPrint("Firebase ID Token obtained (length): ${idToken?.length}");

        if (idToken != null) {
          await _authBackendWithFirebaseToken(idToken);
        } else {
          throw Exception("Gagal mendapatkan ID Token Firebase");
        }
      }
    } catch (e) {
      debugPrint("Google Login Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Google Login Gagal: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- KIRIM TOKEN KE BACKEND ---
  Future<void> _authBackendWithFirebaseToken(String token) async {
    final String url = '${ApiConfig.baseUrl}/auth/firebase';

    try {
      debugPrint("Sending Token to Backend: $url");

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      // --- TAMBAHAN PRINT RESPONSE (DEBUGGING) ---
      debugPrint("========================================");
      debugPrint("GOOGLE BACKEND STATUS: ${response.statusCode}");
      debugPrint("GOOGLE BACKEND BODY: ${response.body}");
      debugPrint("========================================");
      // ---------------------------------------------

      final body = jsonDecode(response.body);

      if (response.statusCode == 200 && (body['status'] == 200 || body['status'] == 'success')) {
        await _processBackendResponse(body);
      } else {
        throw Exception(body['message'] ?? "Sinkronisasi backend gagal");
      }
    } catch (e) {
      debugPrint("Error Backend Sync: $e");
      throw Exception(e.toString());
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
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/navigasi/logo login.png', height: 120),
                const SizedBox(height: 20),
                const Text(
                  'Masuk',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
                ),
                const SizedBox(height: 25),

                _buildTextField(
                  controller: _emailController,
                  hint: 'Email',
                  icon: Icons.email_outlined,
                  obscureText: false,
                  inputType: TextInputType.emailAddress,
                ),

                const SizedBox(height: 15),

                _buildTextField(
                  controller: _passwordController,
                  hint: 'Password',
                  icon: Icons.lock_outline,
                  obscureText: !_isPasswordVisible,
                  suffixIcon: IconButton(
                    icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off, color: Colors.grey),
                    onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                  ),
                ),

                const SizedBox(height: 25),

                // TOMBOL LOGIN EMAIL
                GestureDetector(
                  onTap: _isLoading ? null : _handleLogin,
                  child: Container(
                    width: double.infinity,
                    height: 55,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(colors: [buttonColor, Color(0xFFD76C7A)]),
                      boxShadow: [
                        BoxShadow(color: buttonColor.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))
                      ],
                    ),
                    child: Center(
                      child: _isLoading
                          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Login', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // --- PEMBATAS & TOMBOL GOOGLE ---
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey[300])),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text("atau", style: TextStyle(color: Colors.grey[500])),
                    ),
                    Expanded(child: Divider(color: Colors.grey[300])),
                  ],
                ),

                const SizedBox(height: 20),

                GestureDetector(
                  onTap: _isLoading ? null : _handleGoogleLogin,
                  child: Container(
                    width: double.infinity,
                    height: 55,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset("assets/navigasi/google_logo.png", height: 24),
                        const SizedBox(width: 10),
                        const Text(
                          'Login in with Google',
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account? ", style: TextStyle(color: Colors.grey)),
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const Register())),
                      child: const Text('Register', style: TextStyle(color: buttonColor, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                const Text('© AnemAware', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required bool obscureText,
    TextInputType inputType = TextInputType.text,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0F3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD67B89).withOpacity(0.5), width: 1.5),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: inputType,
        style: const TextStyle(color: Colors.black87),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: Icon(icon, color: const Color(0xFFD67B89)),
          suffixIcon: suffixIcon,
          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 18),
        ),
      ),
    );
  }
}