import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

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
      final token = prefs.getString('token');

      setState(() {
        _fullName = prefs.getString('fullName') ?? "User";
        _email = prefs.getString('email') ?? "";
      });

      if (token == null) return;

      final res = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/auth/me"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'];

        setState(() {
          _fullName = data["full_name"] ?? "User";
          _email = data["email"] ?? "";
          _profileImageUrl = _fixImageUrl(data["profile_image"]);
          _isLoading = false;
        });

        prefs.setString("fullName", _fullName);
        prefs.setString("email", _email);
      }
    } catch (e) {
      debugPrint("Profile error: $e");
    }
  }

  String? _fixImageUrl(String? url) {
    if (url == null) return null;

    if (url.contains("127.0.0.1")) {
      final root = ApiConfig.baseUrl.replaceAll("/api", "");
      return url.replaceAll("http://127.0.0.1:5000", root);
    }
    return url;
  }

  Future<void> _logout() async {
    bool confirmLogout = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Keluar Akun", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Anda yakin ingin keluar?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Batal")),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: _darkPink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
            child: const Text("Keluar", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );

    if (confirmLogout == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
            (route) => false,
      );
    }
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
              SizedBox(height: 50,),
              _buildHeader(),

              const SizedBox(height: 35),

              _sectionTitle("Layanan Kesehatan"),
              _menuCard([
                _menuItem(
                  icon: Icons.medical_services_outlined,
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
            )
                : Container(
              color: Colors.white,
              child: Icon(Icons.person, size: 50, color: _primaryPink),
            ),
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
