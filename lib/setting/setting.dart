import 'dart:convert';
import 'package:anemaware/setting/feed.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Import Pages
import '../list_dokter/listdokter.dart';
import '../login/login.dart';
import 'package:anemaware/setting/about.dart';
import 'package:anemaware/setting/editprofile.dart';
import 'package:anemaware/setting/riwayat.dart';

import '../service/api_config.dart';

class Setting extends StatefulWidget {
  const Setting({super.key});

  @override
  State<Setting> createState() => _SettingState();
}

class _SettingState extends State<Setting> {
  // THEME WARNA PINK
  final Color _primaryPink = const Color(0xFFFF8FA3);
  final Color _darkPink = const Color(0xFFD63A63);
  final Color _bgSoftPink = const Color(0xFFFFF4F6);
  final Color _textDark = const Color(0xFF2E2E2E);

  // 🔐 STORAGE (Wajib ada untuk baca token)
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String _fullName = "Memuat...";
  String _email = "";
  String? _profileImageUrl;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  Future<void> _fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1. Load Cache Dulu (Supaya UI tidak kosong)
      setState(() {
        _fullName = prefs.getString('fullName') ?? "User";
        _email = prefs.getString('email') ?? "";
      });

      // 2. Ambil Token dari Secure Storage (PENTING!)
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        setState(() => _isLoading = false);
        return; // Belum login atau sesi habis
      }

      // 3. Hit API
      final res = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/auth/me"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];

        // Handle struktur data yang mungkin berbeda (kadang langsung data, kadang data['user'])
        final user = data['user'] ?? data;

        setState(() {
          _fullName = user["full_name"] ?? "User";
          _email = user["email"] ?? "";
          _profileImageUrl = _fixImageUrl(user["profile_image"]);
          _isLoading = false;
        });

        // 4. Update Cache
        await prefs.setString("fullName", _fullName);
        await prefs.setString("email", _email);
        if (_profileImageUrl != null) {
          await prefs.setString("profileImage", _profileImageUrl!);
        }
      } else if (res.statusCode == 401) {
        // Token expired, paksa logout
        _forceLogout();
      }
    } catch (e) {
      debugPrint("Profile error: $e");
      if(mounted) setState(() => _isLoading = false);
    }
  }

  // Helper untuk fix URL gambar di Android Emulator
  String? _fixImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;

    // Ganti localhost/127.0.0.1 dengan 10.0.2.2 untuk Emulator Android
    if (url.contains("127.0.0.1") || url.contains("localhost")) {
      return url
          .replaceAll("http://127.0.0.1:5000", ApiConfig.baseUrl.replaceAll('/api', ''))
          .replaceAll("localhost", "10.0.2.2")
          .replaceAll("127.0.0.1", "10.0.2.2");
    }
    return url;
  }

  Future<void> _logout() async {
    bool confirmLogout = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Keluar Akun", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Anda yakin ingin keluar?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: _darkPink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text("Keluar", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    ) ?? false;

    if (confirmLogout) {
      _forceLogout();
    }
  }

  Future<void> _forceLogout() async {
    // 🧹 Bersihkan semua data sesi
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _secureStorage.deleteAll();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Login()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgSoftPink,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: Column(
            children: [
              const SizedBox(height: 50),
              _buildHeader(),

              const SizedBox(height: 35),

              _sectionTitle("Layanan Kesehatan"),
              _menuCard([
                _menuItem(
                  icon: Icons.medical_services,
                  text: "Daftar Dokter",
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const ListDokter())),
                ),
                _divider(),
                _menuItem(
                  icon: Icons.history_rounded,
                  text: "Riwayat Skrining",
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const Riwayat())),
                ),
              ]),

              const SizedBox(height: 24),

              _sectionTitle("Akun & Info"),
              _menuCard([
                _menuItem(
                  icon: Icons.person_outline,
                  text: "Edit Profil",
                  onTap: () async {
                    // Refresh profile setelah kembali dari EditProfile
                    await Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const EditProfile()));
                    _fetchUserProfile();
                  },
                ),
                _divider(),
                _menuItem(
                  icon: Icons.info_outline_rounded,
                  text: "Tentang Aplikasi",
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const About())),
                ),
                _divider(),
                _menuItem(
                  icon: Icons.feedback,
                  text: "Feedback Pengguna",
                  onTap: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const Feed())),
                ),
              ]),

              const SizedBox(height: 35),
              _logoutButton(),

              const SizedBox(height: 25),
              Text("AnemAware v1.0.0", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------
  // UI COMPONENTS MODERN PINK
  // -------------------------

  Widget _buildHeader() {
    return Column(
      children: [
        // Avatar dengan efek shadow elegan
        Container(
          width: 115,
          height: 115,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            border: Border.all(color: _primaryPink, width: 2),
            boxShadow: [
              BoxShadow(
                color: _primaryPink.withOpacity(0.4),
                blurRadius: 25,
                offset: const Offset(0, 12),
              )
            ],
          ),
          child: ClipOval(
            child: _profileImageUrl != null
                ? Image.network(
              _profileImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.person, size: 50, color: _primaryPink);
              },
            )
                : Icon(Icons.person, size: 50, color: _primaryPink),
          ),
        ),

        const SizedBox(height: 15),

        Text(_fullName,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: _textDark)),
        const SizedBox(height: 4),
        Text(_email, style: TextStyle(fontSize: 14, color: Colors.grey[700])),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.grey[800])),
      ),
    );
  }

  Widget _menuCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFE6EC)),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.06),
            blurRadius: 15,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _menuItem({required IconData icon, required String text, required VoidCallback onTap}) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFFFFD8E2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _darkPink),
      ),
      title: Text(text,
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.w500, color: _textDark)),
      trailing: Icon(Icons.arrow_forward_ios_rounded,
          color: Colors.grey[300], size: 16),
    );
  }

  Widget _divider() {
    return Divider(color: Colors.grey[200], thickness: 1, indent: 65);
  }

  Widget _logoutButton() {
    return SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: _logout,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: Colors.red[50],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text("Keluar Akun",
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent)),
          ],
        ),
      ),
    );
  }
}