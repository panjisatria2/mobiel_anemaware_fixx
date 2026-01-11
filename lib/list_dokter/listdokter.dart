import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

// SESUAIKAN IMPORT DENGAN FOLDER KAMU
import '../pesan/list_message.dart';
import '../service/api_config.dart';

class ListDokter extends StatefulWidget {
  const ListDokter({super.key});

  @override
  State<ListDokter> createState() => _ListDokterState();
}

class _ListDokterState extends State<ListDokter> {
  // UI COLOR
  final Color primary = const Color(0xFFD67B89);
  final Color _darkPink = const Color(0xFFD63A63);

  // LOGIC VARS
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  List<dynamic> _doctors = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  // =====================================================
  // 1. FETCH DOCTOR LIST
  // =====================================================
  Future<void> _fetchDoctors() async {
    try {
      final token = await _secureStorage.read(key: 'auth_token');
      final String url = '${ApiConfig.baseUrl}/consultation/doctors';

      // Debugging
      print("🚀 Fetching Doctors from: $url");

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        print("✅ Data Dokter Diterima: ${body['data'].length} orang");

        if (mounted) {
          setState(() {
            _doctors = body['data'];
            _isLoading = false;
          });
        }
      } else {
        print("❌ Gagal Fetch Dokter: ${response.statusCode}");
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error fetching doctors: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // =====================================================
  // 2. BOOKING + BAYAR MIDTRANS
  // =====================================================
  Future<void> _bookAndPay(int doctorId) async {
    // Tampilkan Loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(child: CircularProgressIndicator(color: primary)),
    );

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      final url = '${ApiConfig.baseUrl}/consultation/book';

      print("🛒 Booking Dokter ID: $doctorId");

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'doctor_id': doctorId}),
      );

      if (!mounted) return;
      Navigator.pop(context); // Tutup loading dialog

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        final data = body['data'];

        // Ambil URL Pembayaran Midtrans
        final String paymentUrl = data['payment_url']; // Pastikan key backend benar
        print("💳 Payment URL: $paymentUrl");

        final Uri uri = Uri.parse(paymentUrl);

        if (await canLaunchUrl(uri)) {
          // Buka Browser / Midtrans
          await launchUrl(uri, mode: LaunchMode.externalApplication);

          if (mounted) {
            // Setelah buka midtrans, arahkan user ke List Message
            // Agar mereka bisa cek status konsultasi
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Silakan selesaikan pembayaran Anda")),
            );

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ListMessage()),
            );
          }
        } else {
          _showError("Tidak bisa membuka halaman pembayaran.");
        }
      } else {
        final body = jsonDecode(response.body);
        _showError(body['message'] ?? "Gagal melakukan booking.");
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Tutup loading jika error
      _showError("Terjadi kesalahan koneksi: $e");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: Colors.red, content: Text(msg)),
    );
  }

  // =====================================================
  // 3. HELPER (FIX URL & ONLINE STATUS) - SAMA DENGAN CHAT SCREEN
  // =====================================================

  // Fix Image URL (Versi Cerdas - Google Support)
  String? _fixImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    String cleanUrl = url.trim();

    // Fix Double URL
    if (cleanUrl.contains("/https://")) {
      final split = cleanUrl.split("/https://");
      if (split.length > 1) return "https://${split.last}";
    }

    // URL Valid (External)
    if (cleanUrl.startsWith('http') && !cleanUrl.contains('127.0.0.1') && !cleanUrl.contains('localhost')) {
      return cleanUrl;
    }

    // URL Localhost -> Emulator
    if (cleanUrl.contains('127.0.0.1') || cleanUrl.contains('localhost')) {
      String baseDomain = ApiConfig.baseUrl.replaceAll('/api', '');
      return cleanUrl
          .replaceAll('http://127.0.0.1:5000', baseDomain)
          .replaceAll('http://localhost:5000', baseDomain)
          .replaceAll('localhost', '10.0.2.2')
          .replaceAll('127.0.0.1', '10.0.2.2');
    }

    // URL Relatif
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

  // Parse Online Status (Versi Kuat)
  bool _parseOnlineStatus(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value == 1; // 1 = Online
    if (value is String) {
      String v = value.toLowerCase();
      return v == "1" || v == "true" || v == "online";
    }
    return false;
  }

  String _formatRupiah(dynamic price) {
    int val = int.tryParse(price.toString()) ?? 0;
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(val);
  }

  // =====================================================
  // UI
  // =====================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDEDF1),
      appBar: AppBar(
        backgroundColor: primary,
        title: const Text("Daftar Dokter", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primary))
          : _doctors.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off_rounded, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 10),
            Text("Tidak ada dokter tersedia", style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _doctors.length,
        itemBuilder: (_, i) => _buildDoctorCard(_doctors[i]),
      ),
    );
  }

  Widget _buildDoctorCard(Map<String, dynamic> doctor) {
    final int doctorId = int.tryParse(doctor['id'].toString()) ?? 0;

    // Gunakan Helper Baru
    final String? imgUrl = _fixImageUrl(doctor['image']);
    final bool isOnline = _parseOnlineStatus(doctor['is_online']);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: primary.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // FOTO DOKTER
          Stack(
            children: [
              Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: primary.withOpacity(0.2)),
                ),
                child: ClipOval(
                  child: imgUrl != null
                      ? Image.network(
                    imgUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(Icons.person, size: 35, color: primary),
                  )
                      : Icon(Icons.person, size: 35, color: primary),
                ),
              ),
              // Indikator Online di Foto (Opsional)
              if (isOnline)
                Positioned(
                  bottom: 2, right: 2,
                  child: Container(
                    width: 14, height: 14,
                    decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                )
            ],
          ),
          const SizedBox(width: 15),

          // INFO DOKTER
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor['full_name'] ?? "Dokter",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
                Text(
                  doctor['specialization'] ?? "Umum",
                  style: TextStyle(color: Colors.grey[700], fontSize: 13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: BoxDecoration(
                          color: isOnline ? Colors.green : Colors.grey,
                          shape: BoxShape.circle
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isOnline ? "Online" : "Offline",
                      style: TextStyle(
                          color: isOnline ? Colors.green : Colors.grey,
                          fontSize: 12,
                          fontWeight: FontWeight.w500
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // HARGA + BOOKING
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatRupiah(doctor['price']),
                style: TextStyle(
                    color: _darkPink,
                    fontWeight: FontWeight.bold,
                    fontSize: 15
                ),
              ),
              const SizedBox(height: 10),

              ElevatedButton(
                onPressed: () => _bookAndPay(doctorId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  elevation: 0,
                ),
                child: const Text("Booking", style: TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}