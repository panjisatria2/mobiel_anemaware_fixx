import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../service/api_config.dart';

class EditProfile extends StatefulWidget {
  const EditProfile({super.key});

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final TextEditingController _confirmPassController = TextEditingController();

  XFile? _pickedImage;
  String? _currentImageUrl;

  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  // Tema warna konsisten
  final Color primary = const Color(0xFFD63A63);
  final Color secondary = const Color(0xFFC2185B);
  final Color borderPink = const Color(0xFFD67B89);

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  // ============================================================
  // GET PROFILE
  // ============================================================
  Future<void> _fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];

        setState(() {
          _nameController.text = data['full_name'] ?? "";
          _emailController.text = data['email'] ?? "";
          _currentImageUrl = _fixImageUrl(data['profile_image']);
        });
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
  }

  // Fix URL Localhost
  String? _fixImageUrl(String? url) {
    if (url == null) return null;
    if (url.contains("127.0.0.1") || url.contains("localhost")) {
      final root = ApiConfig.baseUrl.replaceAll("/api", "");
      return url.replaceAll(RegExp(r'http://127.0.0.1:\d+'), root);
    }
    return url;
  }

  // ============================================================
  // UPDATE PROFILE (PUT)
  // ============================================================
  Future<void> _updateProfile() async {
    if (_passController.text.isNotEmpty &&
        _passController.text != _confirmPassController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Konfirmasi password tidak cocok"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final url = Uri.parse('${ApiConfig.baseUrl}/auth/profile');
      var request = http.MultipartRequest('PUT', url);
      request.headers['Authorization'] = 'Bearer $token';

      request.fields['full_name'] = _nameController.text;

      if (_passController.text.isNotEmpty) {
        request.fields['password'] = _passController.text;
      }

      // Upload gambar jika dipilih
      if (_pickedImage != null) {
        if (kIsWeb) {
          final bytes = await _pickedImage!.readAsBytes();
          request.files.add(
            http.MultipartFile.fromBytes(
              'image',
              bytes,
              filename: 'profile.jpg',
            ),
          );
        } else {
          request.files.add(await http.MultipartFile.fromPath(
            'image',
            _pickedImage!.path,
          ));
        }
      }

      final response = await http.Response.fromStream(await request.send());

      if (response.statusCode == 200) {
        await prefs.setString('fullName', _nameController.text);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Profil berhasil diperbarui!"),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        throw Exception(response.body);
      }
    } catch (e) {
      debugPrint("Update error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // PICK IMAGE
  Future<void> _pickImage() async {
    final img = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 65,
    );
    if (img != null) {
      setState(() => _pickedImage = img);
    }
  }

  // ============================================================
  // UI
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),

              const SizedBox(height: 35),
              _buildAvatar(),

              const SizedBox(height: 35),

              _buildLabel("Nama"),
              _buildInput(_nameController),

              const SizedBox(height: 20),

              _buildLabel("Email"),
              _buildInput(_emailController, readOnly: true),

              const SizedBox(height: 20),

              _buildLabel("Password (Opsional)"),
              _buildInput(_passController, obscure: true),

              const SizedBox(height: 20),

              _buildLabel("Konfirmasi Password"),
              _buildInput(_confirmPassController, obscure: true),

              const SizedBox(height: 35),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // WIDGETS
  // ============================================================
  Widget _buildHeader() {
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.arrow_back, color: primary),
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(width: 10),
        Text(
          "Edit Profile",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: primary,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    return Center(
      child: GestureDetector(
        onTap: _pickImage,
        child: Stack(
          children: [
            Container(
              width: 125,
              height: 125,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: borderPink, width: 3),
                color: Colors.white,
              ),
              child: ClipOval(
                child: _pickedImage != null
                    ? (kIsWeb
                    ? Image.network(_pickedImage!.path, fit: BoxFit.cover)
                    : Image.file(File(_pickedImage!.path),
                    fit: BoxFit.cover))
                    : (_currentImageUrl != null
                    ? Image.network(
                  _currentImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _defaultAvatar(),
                )
                    : _defaultAvatar()),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 40,
                height: 40,
                decoration:
                BoxDecoration(color: secondary, shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt,
                    color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultAvatar() {
    return Icon(Icons.person, size: 70, color: borderPink);
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
      ),
    );
  }

  Widget _buildInput(TextEditingController c,
      {bool readOnly = false, bool obscure = false}) {
    return TextField(
      controller: c,
      readOnly: readOnly,
      obscureText: obscure,
      decoration: InputDecoration(
        filled: readOnly,
        fillColor: readOnly ? Colors.grey[200] : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderPink, width: 2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: secondary, width: 2),
        ),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _updateProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: secondary,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        ),
        child: _isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
          "Simpan",
          style: TextStyle(fontSize: 18, color: Colors.white),
        ),
      ),
    );
  }
}
