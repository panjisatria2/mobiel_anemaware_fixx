import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../pesan/list_message.dart';
import '../service/api_config.dart';

class Home extends StatefulWidget {
  final int initialIndex;
  const Home({super.key, this.initialIndex = 0});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  // THEME COLORS
  final Color primaryPink = const Color(0xFFFF8FA3);
  final Color darkPink = const Color(0xFFD63A63);

  // --- DATA USER ---
  String _fullName = "Memuat...";
  String? _profileImageUrl;

  // --- DATA CHAT TERAKHIR ---
  String _lastDoctorName = "Belum ada pesan";
  String _lastStatus = "Mulai konsultasi sekarang";
  int? _lastConsultationId;

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await _fetchUserProfile();
    await _fetchLastConsultation();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  // --- FETCH USER PROFILE ---
  Future<void> _fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token = prefs.getString('token');

      if (token == null) {
        if (mounted) setState(() => _fullName = "Tamu");
        return;
      }

      final cachedName = prefs.getString('fullName');
      if (cachedName != null && mounted) {
        setState(() => _fullName = cachedName);
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/me'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];

        if (mounted) {
          setState(() {
            _fullName = data['full_name'];
            _profileImageUrl = _fixImageUrl(data['profile_image']);
          });
        }

        await prefs.setString('fullName', data['full_name']);
        await prefs.setString('email', data['email']);
        await prefs.setString('role', data['role']);
      }
    } catch (e) {
      print("Error profile: $e");
    }
  }

  // --- FETCH LAST CONSULTATION ---
  Future<void> _fetchLastConsultation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/consultation/mine'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body)['data'];

        if (data.isNotEmpty && mounted) {
          final lastChat = data[0];
          final opponent = lastChat['opponent'];

          setState(() {
            _lastDoctorName = opponent['name'] ?? "Dokter";
            _lastConsultationId = lastChat['id'];

            final status = lastChat['status'];
            if (status == "active") {
              _lastStatus = "Chat Aktif • Ketuk untuk membalas";
            } else if (status == "completed") {
              _lastStatus = "Selesai";
            } else {
              _lastStatus = status;
            }
          });
        }
      }
    } catch (e) {
      print("Error fetching chat: $e");
    }
  }

  String? _fixImageUrl(String? url) {
    if (url == null) return null;
    if (url.contains('127.0.0.1') || url.contains('localhost')) {
      final root = ApiConfig.baseUrl.replaceAll('/api', '');
      return url.replaceAll(RegExp(r'http://127.0.0.1:5000'), root);
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6F9), // soft pink background
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ========================================================
              // HEADER PROFILE
              // ========================================================
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      // FOTO PROFIL
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: primaryPink, width: 2),
                          gradient: LinearGradient(
                            colors: [primaryPink.withOpacity(0.6), darkPink.withOpacity(0.8)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: ClipOval(
                          child: _profileImageUrl != null
                              ? Image.network(
                            _profileImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 35, color: Colors.white),
                          )
                              : const Icon(Icons.person, size: 35, color: Colors.white),
                        ),
                      ),

                      const SizedBox(width: 15),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Halo, Selamat Datang",
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _fullName,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: darkPink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // ICON
                  Row(
                    children: [
                      Image.asset('assets/navigasi/Doorbell.png', height: 28),
                      const SizedBox(width: 15),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ListMessage()),
                        ),
                        child: Image.asset('assets/navigasi/Chat Bubble.png', height: 28),
                      ),
                    ],
                  )
                ],
              ),

              const SizedBox(height: 40),

              // ========================================================
              // LAST MESSAGE
              // ========================================================
              Text(
                "Pesan Terakhir",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkPink),
              ),
              const SizedBox(height: 20),

              InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ListMessage()));
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: darkPink.withOpacity(0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: primaryPink, width: 1.4),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _lastDoctorName,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _lastStatus,
                              style: TextStyle(fontSize: 14, color: Colors.black54),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: darkPink,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text("Lihat Pesan", style: TextStyle(color: Colors.white, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 35),

              // ========================================================
              // ARTICLE
              // ========================================================
              Text(
                "Artikel",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkPink),
              ),
              const SizedBox(height: 20),

              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: primaryPink, width: 1.4),
                  boxShadow: [
                    BoxShadow(
                      color: darkPink.withOpacity(0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        height: 150,
                        width: double.infinity,
                        color: Colors.black12,
                        child: const Center(
                          child: Icon(Icons.article_outlined, size: 55, color: Colors.grey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text("Pentingnya Zat Besi",
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 5),
                    const Text("Admin AnemAware",
                        style: TextStyle(fontSize: 15, color: Colors.black54)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
