import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../pesan/list_message.dart';
import '../service/api_config.dart';

class ListDokter extends StatefulWidget {
  const ListDokter({super.key});

  @override
  State<ListDokter> createState() => _ListDokterState();
}

class _ListDokterState extends State<ListDokter> {
  final Color primary = const Color(0xFFD67B89); // Pink Tema Utama

  List<dynamic> _doctors = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  // =====================================================
  // FETCH DOCTOR LIST
  // =====================================================
  Future<void> _fetchDoctors() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      final String url = '${ApiConfig.baseUrl}/consultation/doctors';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);

        setState(() {
          _doctors = body['data'];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // =====================================================
  // BOOKING + BAYAR MIDTRANS
  // =====================================================
  Future<void> _bookAndPay(int doctorId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final url = '${ApiConfig.baseUrl}/consultation/book';

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'doctor_id': doctorId}),
      );

      Navigator.pop(context);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];

        final String paymentUrl = data['payment_url'];

        // Buka Midtrans
        final Uri uri = Uri.parse(paymentUrl);

        if (await canLaunchUrl(uri)) {
          await launchUrl(
            uri,
            mode: LaunchMode.inAppWebView,
            webViewConfiguration: const WebViewConfiguration(
              enableJavaScript: true,
              enableDomStorage: true,
            ),
          );

          if (mounted) {
            Navigator.push(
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
      if (mounted) Navigator.pop(context);
      _showError("Terjadi kesalahan koneksi.");
    }
  }

  // =====================================================
  // UTIL
  // =====================================================
  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: Colors.red, content: Text(msg)),
    );
  }

  String? _fixImageUrl(String? url) {
    if (url == null) return null;
    if (url.contains('127.0.0.1') || url.contains('localhost')) {
      return url.replaceAll(
        RegExp(r'http://127.0.0.1:5000'),
        ApiConfig.baseUrl.replaceAll('/api', ''),
      );
    }
    return url;
  }

  String _formatRupiah(int price) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(price);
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
        title: const Text("Daftar Dokter", style: TextStyle(color: Colors.white)),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primary))
          : _doctors.isEmpty
          ? const Center(child: Text("Tidak ada dokter tersedia"))
          : ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _doctors.length,
        itemBuilder: (_, i) => _buildDoctorCard(_doctors[i]),
      ),
    );
  }

  Widget _buildDoctorCard(Map<String, dynamic> doctor) {
    final int doctorId = int.tryParse(doctor['id'].toString()) ?? 0;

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
          CircleAvatar(
            radius: 35,
            backgroundColor: primary.withOpacity(0.2),
            backgroundImage: doctor['image'] != null
                ? NetworkImage(_fixImageUrl(doctor['image'])!)
                : null,
            child: doctor['image'] == null
                ? Icon(Icons.person, size: 35, color: primary)
                : null,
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
                ),
                Text(
                  doctor['specialization'] ?? "Umum",
                  style: TextStyle(color: Colors.grey[700], fontSize: 13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 12,
                      color: doctor['is_online'] == true ? Colors.green : Colors.grey,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      doctor['is_online'] == true ? "Online" : "Offline",
                      style: TextStyle(
                        color: doctor['is_online'] == true ? Colors.green : Colors.grey,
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
                _formatRupiah(int.tryParse(doctor['price'].toString()) ?? 0),
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.bold,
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
                  foregroundColor: Colors.white,
                ),
                child: const Text("Booking", style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
