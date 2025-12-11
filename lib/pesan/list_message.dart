import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

import '../pesan/chatscreen.dart';
import '../service/api_config.dart';

class ListMessage extends StatefulWidget {
  const ListMessage({super.key});

  @override
  State<ListMessage> createState() => _ListMessageState();
}

class _ListMessageState extends State<ListMessage> {
  // === THEME COLORS ===
  final Color _primaryPink = const Color(0xFFFF8FA3);
  final Color _darkPink = const Color(0xFFD63A63);
  final Color _bgPink = const Color(0xFFFFF0F3);
  final Color _textDark = const Color(0xFF3D3D3D);

  // Status Colors
  final Color _activeColor = Colors.green;
  final Color _pendingColor = const Color(0xFFFFB74D);
  final Color _finishedColor = Colors.grey;

  List<dynamic> _consultations = [];
  bool _isLoading = true;
  int _currentUserId = 0;
  String _token = "";

  @override
  void initState() {
    super.initState();
    _fetchConsultations();
  }

  // --- FETCH CHAT LIST ---
  Future<void> _fetchConsultations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('token') ?? "";
      _currentUserId = prefs.getInt('userId') ?? 0;

      if (_token.isEmpty) throw Exception("Token tidak ditemukan");

      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/consultation/mine'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];
        if (mounted) {
          setState(() {
            _consultations = data;
            _isLoading = false;
          });
        }
      } else {
        debugPrint("Gagal load chat: ${response.body}");
      }
    } catch (e) {
      debugPrint("Error: $e");
    }

    if (mounted) setState(() => _isLoading = false);
  }

  // Convert URL localhost
  String? _fixImageUrl(String? url) {
    if (url == null) return null;
    if (url.contains('127.0.0.1') || url.contains('localhost')) {
      final base = ApiConfig.baseUrl.replaceAll('/api', '');
      return url.replaceAll(RegExp(r'http://127.0.0.1:5000'), base);
    }
    return url;
  }

  // Format waktu
  String _formatDate(String dateString) {
    try {
      final d = DateTime.parse(dateString).toLocal();
      final n = DateTime.now();
      if (d.day == n.day && d.month == n.month && d.year == n.year) {
        return DateFormat('HH:mm').format(d);
      }
      return DateFormat('dd/MM').format(d);
    } catch (_) {
      return "";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgPink,
      body: SafeArea(
        child: Column(
          children: [
            // === HEADER ===
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Back Button
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ],
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded,
                          size: 20, color: _textDark),
                    ),
                  ),

                  Text(
                    "Pesan Masuk",
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: _darkPink),
                  ),

                  const SizedBox(width: 42), // centering hack
                ],
              ),
            ),

            // === LIST KONTEN ===
            Expanded(
              child: _isLoading
                  ? Center(
                child:
                CircularProgressIndicator(color: _darkPink),
              )
                  : _consultations.isEmpty
                  ? _buildEmpty()
                  : ListView.separated(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 16),
                itemCount: _consultations.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 16),
                itemBuilder: (context, i) =>
                    _buildChatCard(_consultations[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // === KARTU CHAT ===
  Widget _buildChatCard(Map<String, dynamic> item) {
    final int id = item['id'];
    final String statusRaw = item['status'] ?? 'active';
    final opponent = item['opponent'] ?? {};

    final String nama = opponent['name'] ?? "Dokter";
    final String? img = _fixImageUrl(opponent['image']);
    final String waktu = _formatDate(item['updated_at'] ?? "");

    // Status Setup
    Color statusColor;
    String statusText;

    if (statusRaw == "active") {
      statusColor = _activeColor;
      statusText = "Chat Aktif";
    } else if (statusRaw == "pending") {
      statusColor = _pendingColor;
      statusText = "Menunggu";
    } else {
      statusColor = _finishedColor;
      statusText = "Selesai";
    }

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              consultationId: id,
              currentUserId: _currentUserId,
              token: _token,
            ),
          ),
        ).then((_) => _fetchConsultations());
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _primaryPink.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            // Avatar
            Stack(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _primaryPink.withOpacity(0.4),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: img != null
                        ? Image.network(
                      img,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Icon(Icons.person, size: 30, color: _darkPink),
                    )
                        : Icon(Icons.person,
                        size: 30, color: _darkPink),
                  ),
                ),

                // Status Dot (only active)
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
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(width: 16),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris atas
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          nama,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        waktu,
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  Row(
                    children: [
                      // Badge
                      Container(
                        padding:
                        const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: statusColor),
                        ),
                      ),
                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          "Ketuk untuk membuka chat",
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  // === EMPTY STATE ===
  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _primaryPink.withOpacity(0.25),
            ),
            child: Icon(Icons.chat_bubble_outline_rounded,
                size: 50, color: _darkPink),
          ),
          const SizedBox(height: 20),
          Text(
            "Belum ada pesan",
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _darkPink),
          ),
          const SizedBox(height: 4),
          Text(
            "Mulai konsultasi dengan dokter sekarang.",
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}
