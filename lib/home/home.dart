import 'dart:convert';
import 'package:anemaware/home/artikel_detail.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../login/login.dart';
import '../pesan/list_message.dart';
import '../service/api_config.dart';
import '../list_dokter/listdokter.dart';
import '../setting/riwayat.dart';

// ================= MODEL ARTIKEL =================
class ArticleModel {
  final int id;
  final String title;
  final String content;
  final String? imageUrl;
  final String author;
  final String tags;
  final String createdAt;

  ArticleModel({
    required this.id,
    required this.title,
    required this.content,
    this.imageUrl,
    required this.author,
    required this.tags,
    required this.createdAt,
  });

  factory ArticleModel.fromJson(Map<String, dynamic> json) {
    return ArticleModel(
      id: json['id'],
      title: json['title'] ?? "Tanpa Judul",
      content: json['content'] ?? "",
      imageUrl: json['image'], // Bisa null
      author: json['author'] ?? "Admin",
      tags: json['tags'] ?? "Umum",
      createdAt: json['created_at'] ?? "",
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  // 🎨 THEME COLORS
  final Color primaryPink = const Color(0xFFFF8FA3);
  final Color darkPink = const Color(0xFFD63A63);

  // 🔐 STORAGE
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // 👤 USER DATA
  String _fullName = "Sobat AnemAware";
  String? _profileImageUrl;

  // 💬 LAST CHAT
  String _lastDoctorName = "Belum ada pesan";
  String _lastStatus = "Mulai konsultasi sekarang";

  // 📰 ARTICLES DATA
  List<ArticleModel> _articles = [];
  bool _isLoadingArticles = true;

  // 🔄 REFRESH STATE
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  // Fungsi utama untuk memuat semua data
  Future<void> _loadAllData() async {
    setState(() => _isRefreshing = true);
    await Future.wait([
      _fetchUserProfile(),
      _fetchLastConsultation(),
      _fetchArticles(),
    ]);
    if (mounted) setState(() => _isRefreshing = false);
  }

  // ================= FETCH USER PROFILE =================
  Future<void> _fetchUserProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Cek Cache
      final cachedName = prefs.getString('fullName');
      if (mounted && cachedName != null) {
        setState(() => _fullName = cachedName);
      }

      final String? token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        _handleSessionExpired();
        return;
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/auth/me'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];
        final user = data['user'] ?? data;

        final String newName = user['full_name'] ?? "User";
        final String? rawImage = user['profile_image'];
        final String? newImage = (rawImage != null && rawImage.isNotEmpty)
            ? _fixImageUrl(rawImage)
            : null;

        if (mounted) {
          setState(() {
            _fullName = newName;
            _profileImageUrl = newImage;
          });
        }
        await prefs.setString('fullName', newName);
      } else if (response.statusCode == 401) {
        _handleSessionExpired();
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
  }

  // ================= FETCH LAST CONSULTATION =================
  Future<void> _fetchLastConsultation() async {
    try {
      final String? token = await _secureStorage.read(key: 'auth_token');
      if (token == null) return;

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/consultation/mine'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final List data = body['data'] ?? [];

        if (data.isNotEmpty && mounted) {
          final lastChat = data[0];
          final opponent = lastChat['opponent'] ?? {};
          final opponentName = opponent['full_name'] ?? opponent['name'] ?? "Dokter";

          setState(() {
            _lastDoctorName = opponentName;
            final status = lastChat['status'];
            if (status == "active") {
              _lastStatus = "Chat Aktif • Ketuk untuk membalas";
            } else if (status == "completed") {
              _lastStatus = "Konsultasi Selesai";
            } else {
              _lastStatus = status ?? "Menunggu";
            }
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching chat: $e");
    }
  }

  // ================= FETCH ARTICLES =================
  Future<void> _fetchArticles() async {
    try {
      final String? token = await _secureStorage.read(key: 'auth_token');

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/articles'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final List data = body['data'] ?? [];

        if (mounted) {
          setState(() {
            _articles = data.map((json) => ArticleModel.fromJson(json)).toList();
            _isLoadingArticles = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoadingArticles = false);
      }
    } catch (e) {
      debugPrint("Error fetching articles: $e");
      if (mounted) setState(() => _isLoadingArticles = false);
    }
  }

  // ================= LOGOUT SESSION =================
  Future<void> _handleSessionExpired() async {
    if (!mounted) return;
    await _secureStorage.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Sesi habis, silakan login kembali")),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
            (route) => false,
      );
    }
  }

  // ================= FIX IMAGE URL =================
  String _fixImageUrl(String url) {
    if (url.contains('127.0.0.1') || url.contains('localhost')) {
      return url.replaceAll('localhost', '10.0.2.2').replaceAll('127.0.0.1', '10.0.2.2');
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6F9),
      body: RefreshIndicator(
        onRefresh: _loadAllData,
        color: darkPink,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                _buildHeader(),
                const SizedBox(height: 30),

                // DASHBOARD MEDIS (Menu + Chat)
                Text(
                  "Kesehatan",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkPink),
                ),
                const SizedBox(height: 15),
                _buildMedicalDashboard(),
                const SizedBox(height: 30),

                // ARTIKEL SECTION
                Text(
                  "Postingan Terbaru",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkPink),
                ),
                const SizedBox(height: 15),
                _buildArticleList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: primaryPink, width: 2),
                gradient: LinearGradient(
                  colors: [primaryPink.withOpacity(0.6), darkPink.withOpacity(0.8)],
                ),
              ),
              child: ClipOval(
                child: (_profileImageUrl != null)
                    ? Image.network(
                  _profileImageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
                )
                    : const Icon(Icons.person, color: Colors.white, size: 30),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Selamat Datang,", style: TextStyle(fontSize: 13, color: Colors.black54)),
                SizedBox(
                  width: 150,
                  child: Text(
                    _fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkPink),
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          children: [
            _buildIconBtn(
                'assets/navigasi/Chat Bubble.png',
                Icons.chat_bubble_outline,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ListMessage()))),
          ],
        )
      ],
    );
  }

  Widget _buildIconBtn(String assetPath, IconData fallbackIcon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Image.asset(
        assetPath,
        height: 26,
        errorBuilder: (context, error, stackTrace) => Icon(fallbackIcon, color: darkPink, size: 28),
      ),
    );
  }

  // ================= MEDICAL DASHBOARD (GABUNGAN) =================
  Widget _buildMedicalDashboard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD67B89).withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // BAGIAN ATAS: MENU TOMBOL
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                _buildDashboardAction(
                  "Cari Dokter",
                  Icons.person_search_rounded,
                  darkPink,
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ListDokter())),
                ),
                const SizedBox(width: 10), // Spacer
                Container(width: 1, height: 40, color: Colors.grey[200]), // Vertical Divider
                const SizedBox(width: 10), // Spacer
                _buildDashboardAction(
                  "Riwayat",
                  Icons.history_rounded,
                  const Color(0xFF9E859E),
                      () => Navigator.push(context, MaterialPageRoute(builder: (_) => const Riwayat())),
                ),
              ],
            ),
          ),

          // DIVIDER HORIZONTAL
          Divider(height: 1, color: Colors.grey[100], thickness: 1),

          // BAGIAN BAWAH: LAST CHAT / STATUS
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ListMessage())),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F3),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.chat_bubble_outline_rounded, color: darkPink, size: 20),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Status Konsultasi",
                            style: TextStyle(fontSize: 10, color: Colors.grey[500], fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _lastDoctorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          Text(
                            _lastStatus,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: primaryPink),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardAction(String title, IconData icon, Color color, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= LIST ARTIKEL DINAMIS =================
  Widget _buildArticleList() {
    if (_isLoadingArticles) {
      return Center(child: CircularProgressIndicator(color: primaryPink));
    }

    if (_articles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text("Belum ada artikel.", style: TextStyle(color: Colors.grey[400])),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _articles.length,
      separatorBuilder: (context, index) => const SizedBox(height: 15),
      itemBuilder: (context, index) {
        final article = _articles[index];
        return _buildArticleItem(article);
      },
    );
  }

  // ================= ITEM ARTIKEL (TAGS DIPISAH) =================
  Widget _buildArticleItem(ArticleModel article) {
    // 1. Pecah string tags berdasarkan koma
    List<String> tagsList = article.tags.split(',').where((t) => t.trim().isNotEmpty).toList();
    if (tagsList.isEmpty) tagsList = ["Umum"]; // Default jika kosong

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ArticleDetail(
              articleId: article.id,
              initialTitle: article.title,
              initialImage: article.imageUrl,
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Gambar Artikel
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: Container(
                height: 160,
                width: double.infinity,
                color: Colors.grey[200],
                child: article.imageUrl != null
                    ? Image.network(
                  _fixImageUrl(article.imageUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Center(child: Icon(Icons.broken_image, color: Colors.grey[400])),
                )
                    : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.article_outlined, size: 40, color: Colors.grey[400]),
                      const SizedBox(height: 8),
                      Text("AnemAware Artikel", style: TextStyle(color: Colors.grey[400]))
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- PERUBAHAN: TAMPILAN TAGS DIPISAH ---
                  Wrap(
                    spacing: 8.0, // Jarak antar tag horizontal
                    runSpacing: 4.0, // Jarak antar baris (jika tag banyak)
                    children: tagsList.map((tag) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: primaryPink.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag.trim().toUpperCase(),
                          style: TextStyle(
                            color: darkPink,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  // ----------------------------------------
                  const SizedBox(height: 8),
                  // Judul
                  Text(
                    article.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  // Isi Singkat
                  Text(
                    article.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}