import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart'; // Untuk kIsWeb
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../service/api_config.dart';

class EditProfile extends StatefulWidget {
  const EditProfile({super.key});

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  // 🎨 TEMA WARNA
  final Color primary = const Color(0xFFD63A63);
  final Color secondary = const Color(0xFFC2185B);
  final Color borderPink = const Color(0xFFD67B89);

  // 🔐 STORAGE
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // 📝 CONTROLLERS
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final TextEditingController _confirmPassController = TextEditingController();

  XFile? _pickedImage;
  String? _currentImageUrl;
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  // ============================================================
  // 1. LOAD USER DATA
  // ============================================================
  Future<void> _fetchUserProfile() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];

        // Backend kamu mengembalikan data flat di endpoint /me (tanpa key 'user')
        // Jadi kita pakai 'data' langsung
        final user = data;

        if (mounted) {
          setState(() {
            _nameController.text = user['full_name'] ?? "";
            _emailController.text = user['email'] ?? "";
            _currentImageUrl = _fixImageUrl(user['profile_image']);
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
  }

  String? _fixImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.contains("127.0.0.1") || url.contains("localhost")) {
      return url
          .replaceAll("http://127.0.0.1:5000", ApiConfig.baseUrl.replaceAll('/api', ''))
          .replaceAll("localhost", "10.0.2.2")
          .replaceAll("127.0.0.1", "10.0.2.2");
    }
    return url;
  }

  // ============================================================
  // 2. UPDATE PROFILE
  // ============================================================
  Future<void> _updateProfile() async {
    // Validasi Password
    if (_passController.text.isNotEmpty) {
      if (_passController.text.length < 6) {
        _showSnackBar("Password minimal 6 karakter", Colors.orange);
        return;
      }
      if (_passController.text != _confirmPassController.text) {
        _showSnackBar("Konfirmasi password tidak cocok", Colors.red);
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) throw Exception("Sesi habis, silakan login ulang.");

      // 🔥 FIX ENDPOINT: Sesuai kode backend Python kamu -> /auth/profile
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/profile');

      var request = http.MultipartRequest('PUT', url);
      request.headers['Authorization'] = 'Bearer $token';

      // Kirim Data
      request.fields['full_name'] = _nameController.text;

      if (_passController.text.isNotEmpty) {
        request.fields['password'] = _passController.text;
      }

      // Kirim Gambar
      if (_pickedImage != null) {
        if (kIsWeb) {
          final bytes = await _pickedImage!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes(
              'image', bytes, filename: 'profile.jpg'
          ));
        } else {
          request.files.add(await http.MultipartFile.fromPath(
              'image', _pickedImage!.path
          ));
        }
      }

      debugPrint("Mengirim update ke: $url");

      // Eksekusi Request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      // 🔍 DEBUGGING
      debugPrint("Status Code: ${response.statusCode}");
      debugPrint("Response Body: ${response.body}");

      if (response.statusCode == 200) {
        // Cek apakah response HTML (Error) atau JSON (Sukses)
        if (response.body.trim().startsWith("<!doctype html>") ||
            response.body.trim().startsWith("<html")) {
          throw Exception("Server Error (HTML Response). Cek Console.");
        }

        try {
          // Update Cache Lokal
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fullName', _nameController.text);

          if (mounted) {
            _showSnackBar("Profil berhasil diperbarui!", Colors.green);
            Navigator.pop(context); // Kembali ke menu Setting
          }
        } catch (e) {
          throw Exception("Gagal membaca respon server: $e");
        }
      } else {
        throw Exception("Gagal Update (${response.statusCode})");
      }
    } catch (e) {
      debugPrint("Update Error: $e");
      if (mounted) {
        String msg = e.toString().replaceAll("Exception: ", "");
        _showSnackBar(msg, Colors.red);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // 3. PICK IMAGE
  // ============================================================
  Future<void> _pickImage() async {
    final img = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 50, // Kompresi agar upload cepat
      maxWidth: 600,    // Resize
    );
    if (img != null) {
      setState(() => _pickedImage = img);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  // ============================================================
  // UI LAYOUT
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      appBar: AppBar(
        title: const Text("Edit Profil", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Color(0xFFFFF4F6),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAvatarSection(),
              const SizedBox(height: 30),

              _buildInputLabel("Nama Lengkap"),
              _buildTextField(_nameController, Icons.person_outline),

              const SizedBox(height: 20),

              _buildInputLabel("Email"),
              _buildTextField(_emailController, Icons.email_outlined, readOnly: true),

              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 10),

              const Text("Ubah Password (Opsional)",
                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),

              _buildInputLabel("Password Baru"),
              _buildTextField(_passController, Icons.lock_outline, obscure: true),

              const SizedBox(height: 20),

              _buildInputLabel("Konfirmasi Password"),
              _buildTextField(_confirmPassController, Icons.lock_reset, obscure: true),

              const SizedBox(height: 40),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return Center(
      child: Stack(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderPink, width: 3),
              color: Colors.white,
            ),
            child: ClipOval(
              child: _pickedImage != null
                  ? (kIsWeb
                  ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
                  : Image.file(File(_pickedImage!.path), fit: BoxFit.cover))
                  : (_currentImageUrl != null
                  ? Image.network(
                _currentImageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(Icons.person, size: 60, color: borderPink),
              )
                  : Icon(Icons.person, size: 60, color: borderPink)),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: secondary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(label, style: TextStyle(color: primary, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildTextField(TextEditingController controller, IconData icon,
      {bool readOnly = false, bool obscure = false}) {
    return Container(
      decoration: BoxDecoration(
        color: readOnly ? Colors.grey[200] : Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: readOnly ? [] : [
          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        obscureText: obscure,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: readOnly ? Colors.grey : borderPink),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _updateProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 5,
        ),
        child: _isLoading
            ? const SizedBox(width: 24, height: 24,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Text("Simpan Perubahan",
            style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}