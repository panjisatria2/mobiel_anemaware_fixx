import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

import '../screen/homepage.dart';
import '../service/api_config.dart';
import '../skrining/hasil.dart'; // Import halaman Hasil untuk detail

class Riwayat extends StatefulWidget {
  const Riwayat({super.key});

  @override
  State<Riwayat> createState() => _RiwayatState();
}

class _RiwayatState extends State<Riwayat> {
  // 🎨 COLORS
  final Color primary = const Color(0xFFD63A63);
  final Color background = const Color(0xFFFDEDF1);

  // 🔐 STORAGE
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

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
      // 1. Ambil Token dari Secure Storage (Bukan SharedPreferences)
      final token = await _secureStorage.read(key: 'auth_token');

      if (token == null) {
        // Handle jika token hilang (Redirect ke Login idealnya)
        if (mounted) setState(() => _isLoading = false);
        return;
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
        if (mounted) {
          setState(() {
            _historyData = body['data'] ?? []; // Safety check jika null
            _isLoading = false;
          });
        }
      } else {
        // Handle error lain
        debugPrint("Error Fetching: ${response.statusCode}");
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error Connection: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --- FORMAT TANGGAL (Pake Library Intl biar rapi) ---
  String _formatDate(String? dateString) {
    if (dateString == null) return "-";
    try {
      final dt = DateTime.parse(dateString).toLocal(); // Convert ke jam lokal
      // Format: 22 Des 2024, 14:30
      return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return dateString;
    }
  }

  // --- LOGIC WARNA & ICON ---
  Map<String, dynamic> _getStatusStyle(String? risk) {
    if (risk == "TINGGI") {
      return {
        'color': Colors.red,
        'icon': Icons.warning_rounded,
        'bg': Colors.red.withOpacity(0.1),
      };
    } else if (risk == "SEDANG") {
      return {
        'color': Colors.orange,
        'icon': Icons.info_rounded,
        'bg': Colors.orange.withOpacity(0.1),
      };
    } else if (risk == "NORMAL" || risk == "RENDAH") {
      return {
        'color': Colors.green,
        'icon': Icons.check_circle_rounded,
        'bg': Colors.green.withOpacity(0.1),
      };
    }
    return {
      'color': Colors.grey,
      'icon': Icons.help_outline,
      'bg': Colors.grey.withOpacity(0.1),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Color(0xFFD67B89),
        elevation: 0,
        title: const Text(
          'Rekam Medis Skrining',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () {
            // Kembali ke Home Tab Profile (Index 3) atau Tab Home (Index 0)
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (_) => const HomePage(initialIndex: 0),
              ),
              (route) => false,
            );
          },
        ),
      ),

      // Fitur Pull-to-Refresh
      body: RefreshIndicator(
        onRefresh: _fetchHistory,
        backgroundColor: Color(0xFFFDEDF1),
        color: primary,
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
    // Stack agar ListView tetap ada (untuk fungsi refresh) meski kosong
    return ListView(
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.3),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.history_toggle_off, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 15),
              Text(
                "Belum ada riwayat skrining",
                style: TextStyle(color: Colors.grey[600], fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- UI LIST DATA ---
  Widget _buildList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: _historyData.length,
      itemBuilder: (context, index) {
        final item = _historyData[index];

        // Parsing Data Aman (Handle beda nama key backend)
        final String date = item['created_at'] ?? DateTime.now().toString();
        final String risk =
            item['risk'] ??
            item['risk_level'] ??
            'UNKNOWN'; // Cek dua kemungkinan key

        // Ambil HB (bisa hb, hb_prediction, atau nested di prediction)
        double hb = 0.0;
        if (item['hb'] != null)
          hb = double.parse(item['hb'].toString());
        else if (item['hb_prediction'] != null)
          hb = double.parse(item['hb_prediction'].toString());

        final style = _getStatusStyle(risk);

        return GestureDetector(
          onTap: () {
            // 🔥 FITUR KLIK: Buka Detail Hasil lagi
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => Hasil(resultData: item)),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 15),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                // 1. Icon Status
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: style['bg'],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style['icon'], color: style['color'], size: 24),
                ),

                const SizedBox(width: 15),

                // 2. Info Utama
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatDate(date),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Risiko $risk",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: style['color'],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Hb Prediksi: ${hb > 0 ? hb.toStringAsFixed(1) : '-'} g/dL",
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. Panah Navigasi
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
