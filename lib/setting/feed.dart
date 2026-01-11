import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../service/api_config.dart';
import '../login/login.dart';

class Feed extends StatefulWidget {
  const Feed({super.key});

  @override
  State<Feed> createState() => _FeedState();
}

class _FeedState extends State<Feed> {
  // 🎨 THEME COLORS
  final Color primaryPink = const Color(0xFFFF8FA3);
  final Color darkPink = const Color(0xFFD63A63);

  // 🔐 STORAGE
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // 📝 STATE
  final TextEditingController _commentController = TextEditingController();
  int _selectedRating = 0;
  bool _isSubmitting = false;

  // ================= FUNGSI POST =================
  Future<void> _submitFeedback() async {
    // 1. Validasi Input di Sisi Flutter
    // (Backend juga validasi, tapi kita cegah request sia-sia di sini)
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Mohon pilih jumlah bintang terlebih dahulu!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      // 2. Ambil Token (Wajib karena @jwt_required di Python)
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) {
        _handleSessionExpired();
        return;
      }

      // 3. Persiapan Request
      // Pastikan ApiConfig.baseUrl sudah mengarah ke /api jika prefix di python /api/feedback
      // Contoh: http://10.0.2.2:5000/api
      final url = Uri.parse('${ApiConfig.baseUrl}/feedback/');

      debugPrint("🚀 Sending Feedback to: $url");

      final response = await http.post(
        url,
        headers: {
          'Authorization': 'Bearer $token', // Header Auth
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'rating': _selectedRating, // Mengirim Int sesuai backend (rating = int(rating))
          'comment': _commentController.text, // Mengirim String
        }),
      );

      debugPrint("📥 Status Code: ${response.statusCode}");
      debugPrint("📥 Response Body: ${response.body}");

      // 4. Cek Error HTML (Safety Net)
      if (response.body.trim().startsWith("<")) {
        throw Exception("Server Error (HTML Response). Pastikan URL API benar.");
      }

      final body = jsonDecode(response.body);

      // 5. Handle Response
      // Backend Python mengembalikan 201 jika sukses
      if (response.statusCode == 201 || response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Terima kasih! Feedback berhasil dikirim."),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Tutup halaman
        }
      }
      // Handle Unauthorized (Token Expired/Invalid)
      else if (response.statusCode == 401) {
        _handleSessionExpired();
      }
      // Handle Validation Error dari Python (misal: rating diluar 1-5, comment kepanjangan)
      else if (response.statusCode == 400) {
        throw Exception(body['message'] ?? "Input tidak valid");
      }
      else {
        throw Exception(body['message'] ?? "Gagal mengirim data");
      }

    } catch (e) {
      debugPrint("❌ Error Feedback: $e");
      if (mounted) {
        String message = e.toString().replaceAll("Exception: ", "");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _handleSessionExpired() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Sesi habis, silakan login lagi")),
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const Login()),
          (route) => false,
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF6F9),
      appBar: AppBar(
        title: const Text(
          "Beri Masukan",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryPink.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.rate_review_rounded, size: 60, color: darkPink),
            ),
            const SizedBox(height: 20),

            const Text(
              "Bagaimana pengalaman Anda?",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Penilaian Anda membantu kami berkembang.",
              style: TextStyle(color: Colors.grey[600]),
            ),

            const SizedBox(height: 30),

            // INPUT CARD
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Column(
                children: [
                  // ⭐ RATING
                  const Text("Berikan Rating", style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final starIndex = index + 1;
                      return IconButton(
                        iconSize: 40,
                        onPressed: () {
                          setState(() => _selectedRating = starIndex);
                        },
                        icon: Icon(
                          starIndex <= _selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: Colors.amber,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                      );
                    }),
                  ),
                  if (_selectedRating > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _getRatingLabel(_selectedRating),
                        style: TextStyle(color: darkPink, fontWeight: FontWeight.bold),
                      ),
                    ),

                  const SizedBox(height: 25),

                  // 📝 COMMENT
                  TextField(
                    controller: _commentController,
                    maxLines: 5,
                    maxLength: 2000, // Sesuai validasi backend (max 2000)
                    decoration: InputDecoration(
                      hintText: "Ceritakan pengalaman atau saran Anda...",
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                      filled: true,
                      fillColor: const Color(0xFFFAFAFA),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 🚀 BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitFeedback,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: darkPink,
                        disabledBackgroundColor: darkPink.withOpacity(0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      )
                          : const Text(
                        "Kirim Masukan",
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getRatingLabel(int rating) {
    switch (rating) {
      case 1: return "Sangat Buruk";
      case 2: return "Buruk";
      case 3: return "Cukup";
      case 4: return "Baik";
      case 5: return "Sangat Baik";
      default: return "";
    }
  }
}