import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

// SESUAIKAN IMPORT DENGAN FOLDER KAMU
import '../pesan/chatscreen.dart';
import '../service/api_config.dart';

class ListMessage extends StatefulWidget {
  const ListMessage({super.key});

  @override
  State<ListMessage> createState() => _ListMessageState();
}

class _ListMessageState extends State<ListMessage> {
  // --- WARNA ---
  final Color _primaryPink = const Color(0xFFFF8FA3);
  final Color _darkPink = const Color(0xFFD63A63);
  final Color _bgPink = const Color(0xFFFFF0F3);
  final Color _textDark = const Color(0xFF3D3D3D);

  // --- STATUS COLORS ---
  final Color _activeColor = Colors.green;
  final Color _pendingColor = const Color(0xFFFFB74D);
  final Color _finishedColor = Colors.grey;

  // --- STORAGE ---
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // --- STATE DATA ---
  List<dynamic> _consultations = [];
  bool _isLoading = true;
  String? _errorMessage;

  int _currentUserId = 0;
  String _token = "";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _fetchConsultations();
  }

  // ================= 1. AMBIL DATA DARI API =================
  Future<void> _fetchConsultations() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      _token = await _secureStorage.read(key: 'auth_token') ?? "";
      String? userIdStr = await _secureStorage.read(key: 'user_id');

      if (userIdStr != null) {
        _currentUserId = int.tryParse(userIdStr) ?? 0;
      }

      if (_token.isEmpty) {
        throw Exception("Sesi kadaluarsa, silakan login kembali.");
      }

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/consultation/mine'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final data = body['data'];

        if (mounted) {
          setState(() {
            _consultations = data;
            _isLoading = false;
          });
        }
      } else {
        throw Exception("Gagal memuat pesan (${response.statusCode})");
      }
    } catch (e) {
      debugPrint("Error fetching chats: $e");
      if (mounted) {
        setState(() {
          _errorMessage = "Gagal memuat data. Periksa koneksi internet.";
          _isLoading = false;
        });
      }
    }
  }

  // ================= 2. FUNGSI PERBAIKAN URL GAMBAR =================
  String? _fixImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;

    String cleanUrl = url.trim();

    // Fix Double URL (Ngrok + Google)
    if (cleanUrl.contains("/https://")) {
      final split = cleanUrl.split("/https://");
      if (split.length > 1) return "https://${split.last}";
    }
    if (cleanUrl.contains("/http://")) {
      final split = cleanUrl.split("/http://");
      if (split.length > 1) return "http://${split.last}";
    }

    // URL External Valid
    if (cleanUrl.startsWith('http') &&
        !cleanUrl.contains('127.0.0.1') &&
        !cleanUrl.contains('localhost')) {
      return cleanUrl;
    }

    // URL Localhost -> Emulator/Ngrok
    if (cleanUrl.contains('127.0.0.1') || cleanUrl.contains('localhost')) {
      String baseDomain = ApiConfig.baseUrl.replaceAll('/api', '');
      return cleanUrl
          .replaceAll('http://127.0.0.1:5000', baseDomain)
          .replaceAll('http://localhost:5000', baseDomain)
          .replaceAll('localhost', '10.0.2.2')
          .replaceAll('127.0.0.1', '10.0.2.2');
    }

    // URL Relatif -> Tambah Domain
    if (!cleanUrl.startsWith('http')) {
      String baseDomain = ApiConfig.baseUrl.replaceAll('/api', '');
      if (cleanUrl.startsWith('/')) cleanUrl = cleanUrl.substring(1);

      if (baseDomain.endsWith('/')) {
        return "$baseDomain$cleanUrl";
      } else {
        return "$baseDomain/$cleanUrl";
      }
    }

    return cleanUrl;
  }

  // ================= 3. FORMAT TANGGAL =================
  String _formatDate(String dateString) {
    try {
      final d = DateTime.parse(dateString).toLocal();
      final n = DateTime.now();
      if (d.day == n.day && d.month == n.month && d.year == n.year) {
        return DateFormat('HH:mm').format(d);
      }
      return DateFormat('dd/MM/yyyy').format(d);
    } catch (_) {
      return "";
    }
  }

  // ================= UI (DENGAN APP BAR) =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgPink,

      // --- APP BAR BARU DI SINI ---
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0, // Flat design agar terlihat modern
        centerTitle: true,
        scrolledUnderElevation: 0, // Mencegah perubahan warna saat scroll

        // Tombol Back Custom
        leadingWidth: 70, // Memberi ruang lebih lebar untuk tombol custom
        leading: Padding(
          padding: const EdgeInsets.only(left: 20, top: 8, bottom: 8),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 4, offset: const Offset(0, 2))
                  ]
              ),
              child: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _textDark),
            ),
          ),
        ),

        // Judul Halaman
        title: Text(
          "Pesan Masuk",
          style: TextStyle(
            color: _darkPink,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),

      // --- BODY ---
      body: SafeArea(
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: _darkPink))
            : _errorMessage != null
            ? _buildErrorState()
            : _consultations.isEmpty
            ? _buildEmpty()
            : RefreshIndicator(
          onRefresh: _loadData,
          color: _darkPink,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(), // Agar bisa di-refresh meski list pendek
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            itemCount: _consultations.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, i) => _buildChatCard(_consultations[i]),
          ),
        ),
      ),
    );
  }

  Widget _buildChatCard(Map<String, dynamic> item) {
    final int id = item['id'];
    final String statusRaw = item['status'] ?? 'active';
    final opponent = item['opponent'] ?? {};
    final String nama = opponent['full_name'] ?? opponent['name'] ?? "Dokter";

    // Fix URL Gambar
    String? rawUrl = opponent['image'] ?? opponent['profile_image'];
    final String? img = _fixImageUrl(rawUrl);

    final String waktu = _formatDate(item['updated_at'] ?? item['created_at'] ?? "");

    Color statusColor = statusRaw == "active" ? _activeColor : (statusRaw == "pending" ? _pendingColor : _finishedColor);
    String statusText = statusRaw == "active" ? "Chat Aktif" : (statusRaw == "pending" ? "Menunggu" : "Selesai");

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () async {
        if (_currentUserId == 0) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("ID User belum termuat. Coba refresh halaman."))
          );
          return;
        }

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              consultationId: id,
              currentUserId: _currentUserId,
              token: _token,
            ),
          ),
        );
        _loadData();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _primaryPink.withOpacity(0.3)),
            boxShadow: [
              BoxShadow(color: Colors.grey.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 4))
            ]
        ),
        child: Row(
          children: [
            // AVATAR
            Stack(
              children: [
                Container(
                    width: 55,
                    height: 55,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _primaryPink.withOpacity(0.4), width: 2)
                    ),
                    child: ClipOval(
                        child: (img != null && img.isNotEmpty)
                            ? Image.network(
                            img,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(Icons.person, size: 30, color: _darkPink)
                        )
                            : Icon(Icons.person, size: 30, color: _darkPink)
                    )
                ),
                if (statusRaw == "active")
                  Positioned(
                      bottom: 3,
                      right: 3,
                      child: Container(
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.green,
                              border: Border.all(color: Colors.white, width: 2)
                          )
                      )
                  ),
              ],
            ),
            const SizedBox(width: 16),

            // CONTENT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text(
                                nama,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _textDark),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis
                            )
                        ),
                        const SizedBox(width: 8),
                        Text(waktu, style: TextStyle(fontSize: 12, color: Colors.grey.shade500))
                      ]
                  ),
                  const SizedBox(height: 6),
                  Row(
                      children: [
                        Container(
                            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                            decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6)
                            ),
                            child: Text(
                                statusText,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)
                            )
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                "Ketuk untuk chat",
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis
                            )
                        )
                      ]
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(height: MediaQuery.of(context).size.height * 0.2),
              Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _primaryPink.withOpacity(0.25)
                            ),
                            child: Icon(Icons.chat_bubble_outline_rounded, size: 50, color: _darkPink)
                        ),
                        const SizedBox(height: 20),
                        Text(
                            "Belum ada pesan",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _darkPink)
                        ),
                        const SizedBox(height: 4),
                        Text(
                            "Mulai konsultasi dengan dokter sekarang.",
                            style: TextStyle(color: Colors.grey.shade600)
                        )
                      ]
                  )
              )
            ]
        )
    );
  }

  Widget _buildErrorState() {
    return Center(
        child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off_rounded, size: 60, color: Colors.grey.shade400),
                  const SizedBox(height: 20),
                  Text(
                      _errorMessage ?? "Terjadi Kesalahan",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600)
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                      onPressed: _loadData,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _darkPink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                      ),
                      child: const Text("Coba Lagi")
                  )
                ]
            )
        )
    );
  }
}