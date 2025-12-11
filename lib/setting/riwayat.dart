import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../screen/homepage.dart';
import '../service/api_config.dart';

class Riwayat extends StatefulWidget {
  const Riwayat({super.key});

  @override
  State<Riwayat> createState() => _RiwayatState();
}

class _RiwayatState extends State<Riwayat> {
  // Tema warna pink
  final Color primary = const Color(0xFFD63A63);
  final Color softPink = const Color(0xFFFF8FA3);

  List<dynamic> _historyData = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  // --- FUNGSI API ---
  Future<void> _fetchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception("Token tidak ditemukan, silakan login ulang.");
      }

      final String url = '${ApiConfig.baseUrl}/screening/history';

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
          _historyData = body['data'];
          _isLoading = false;
        });
      } else {
        throw Exception("Gagal memuat data: ${response.statusCode}");
      }
    } catch (e) {
      print("Error: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --- FORMAT TANGGAL ---
  String _formatDate(String? dateString) {
    if (dateString == null) return "-";
    try {
      final dt = DateTime.parse(dateString);
      return "${dt.day}/${dt.month}/${dt.year} • ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
    } catch (_) {
      return dateString;
    }
  }

  // --- WARNA STATUS ---
  Color _getStatusColor(String? risk) {
    if (risk == "TINGGI") return Colors.red;
    if (risk == "SEDANG") return Colors.orange;
    if (risk == "NORMAL" || risk == "RENDAH") return Colors.green;
    return primary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7), // soft pink background
      appBar: AppBar(
        backgroundColor: primary,
        title: const Text(
          'Rekam Medis',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const HomePage(initialIndex: 3),
              ),
            );
          },
        ),
      ),

      body: SafeArea(
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: primary))
            : _historyData.isEmpty
            ? _buildEmptyState()
            : _buildList(),
      ),
    );
  }

  // --- UI JIKA KOSONG ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 10),
          const Text(
            "Belum ada riwayat skrining",
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // --- UI LIST DATA ---
  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _historyData.length,
      itemBuilder: (context, index) {
        final item = _historyData[index];

        final String date = item['created_at'] ?? DateTime.now().toString();
        final String risk = item['risk_level'] ?? 'UNKNOWN';
        final double hb =
            double.tryParse(item['hb_prediction'].toString()) ?? 0.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: _getStatusColor(risk).withOpacity(0.4),
              width: 1.3,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.pink.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Row tanggal & badge ---
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDate(date),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),

                    // Badge status
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(risk).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        risk,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(risk),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // --- Hasil Skrining ---
                Text.rich(
                  TextSpan(
                    style: const TextStyle(
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                    children: [
                      const TextSpan(text: 'Hasil Skrining: '),
                      TextSpan(
                        text: 'Anemia $risk (Hb: $hb)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(risk),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // --- Keterangan ---
                Text(
                  risk == "TINGGI"
                      ? 'Keterangan: Perlu pemeriksaan lanjutan ke fasilitas kesehatan.'
                      : 'Keterangan: Kondisi tubuh terjaga dengan baik.',
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
