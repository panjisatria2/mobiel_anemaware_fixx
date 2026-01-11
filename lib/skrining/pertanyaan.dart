import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart'; // Untuk kIsWeb
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'hasil.dart'; // Pastikan file hasil.dart ada
import '../service/api_config.dart';

class Pertanyaan extends StatefulWidget {
  final XFile? imgKonjungtiva;
  final XFile? imgKuku;

  const Pertanyaan({
    super.key,
    this.imgKonjungtiva,
    this.imgKuku,
  });

  @override
  State<Pertanyaan> createState() => _PertanyaanState();
}

class _PertanyaanState extends State<Pertanyaan> {
  // 🎨 COLORS
  final Color primary = const Color(0xFFD63A63);
  final Color bgSoft = const Color(0xFFFDF5F7);

  // 🔐 Secure Storage
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // ================== DATA PERTANYAAN ==================
  // ID di sini WAJIB sama dengan key di Backend Python (BASE_WEIGHTS)
  final List<Map<String, dynamic>> _daftarPertanyaan = [
    {
      "id": "lemas",
      "pertanyaan": "Seberapa sering kamu merasa lemas atau mager padahal aktivitasmu biasa aja?",
      "opsi": ["Tidak", "Kadang", "Sering"]
    },
    {
      "id": "pusing",
      "pertanyaan": "Sering merasa pusing, kliyengan, atau pandangan gelap pas bangun dari duduk?",
      "opsi": ["Tidak", "Kadang", "Sering"]
    },
    {
      "id": "fokus",
      "pertanyaan": "Susah fokus pas belajar atau ngantuk berat di kelas?",
      "opsi": ["Tidak", "Kadang", "Sering"]
    },
    {
      "id": "pucat",
      "pertanyaan": "Apakah wajah, bibir, atau kelopak matamu terlihat pucat?",
      "opsi": ["Tidak", "Kadang", "Terlihat Jelas"]
    },
    {
      "id": "jantung",
      "pertanyaan": "Jantung deg-degan atau ngos-ngosan pas naik tangga/jalan cepat?",
      "opsi": ["Tidak", "Kadang", "Sering"]
    },
    {
      "id": "haid_banyak",
      "pertanyaan": "Pas lagi haid, apakah darahnya keluar banyak banget (ganti pembalut < 3 jam)?",
      "opsi": ["Tidak", "Hari 1-2 saja", "Tiap Haid"]
    },
    {
      "id": "haid_lama",
      "pertanyaan": "Apakah durasi haid kamu panjang (lebih dari 7 hari)?",
      "opsi": ["Tidak", "Jarang", "Selalu"]
    },
  ];

  final Map<String, String> _jawabanUser = {};

  // ================== HELPER PENTING (FIX BACKEND) ==================
  // Backend Python pakai: SCORE_MULTIPLIER = { 0: 0.0, 1: 0.5, 2: 1.0 }
  // Jadi kita harus ubah teks user menjadi angka 0, 1, atau 2.
  int _convertAnswerToInt(String answer) {
    switch (answer) {
      case "Tidak":
        return 0;

      case "Kadang":
      case "Hari 1-2 saja":
      case "Jarang":
        return 1;

      case "Sering":
      case "Terlihat Jelas":
      case "Tiap Haid":
      case "Selalu":
        return 2;

      default:
        return 0;
    }
  }

  // ================== API LOGIC ==================
  Future<void> _processToApi(Function(bool) setLoading) async {
    setLoading(true);

    try {
      final token = await _secureStorage.read(key: 'auth_token');
      if (token == null) throw Exception("Sesi habis, silakan login ulang.");

      // Endpoint API Flask
      var uri = Uri.parse('${ApiConfig.baseUrl}/screening/');

      var request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';

      // 1. Tambah Foto (Jika ada)
      if (widget.imgKonjungtiva != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'eye_image', widget.imgKonjungtiva!.path,
        ));
      }

      if (widget.imgKuku != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'nail_image', widget.imgKuku!.path,
        ));
      }

      // 2. Tambah Gejala (Konversi ke JSON berisi ANGKA)
      // Flask mengharapkan: {"lemas": 2, "pusing": 0, ...}
      Map<String, int> symptomsMap = {};
      _jawabanUser.forEach((key, value) {
        symptomsMap[key] = _convertAnswerToInt(value);
      });

      // Kirim sebagai string JSON
      request.fields['symptoms'] = jsonEncode(symptomsMap);

      debugPrint("🚀 Mengirim data: $symptomsMap");

      // 3. KIRIM DENGAN TIMEOUT (AI Butuh Waktu)
      var streamedResponse = await request.send().timeout(
        const Duration(seconds: 90), // Beri waktu 90 detik karena load model AI pertama kali lama
        onTimeout: () {
          throw Exception("Waktu habis. Server AI sedang memproses data.");
        },
      );

      var response = await http.Response.fromStream(streamedResponse);

      debugPrint("📥 Status Code: ${response.statusCode}");
      debugPrint("📥 Response Body: ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);

        if (mounted) {
          Navigator.pop(context); // Tutup Dialog Loading

          // Pindah ke Halaman Hasil dengan data dari Backend
          // Data backend: { "hb": 12.5, "risk": "SEDANG", "score": 65, "symptoms": "..." }
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => Hasil(resultData: body['data']),
            ),
          );
        }
      } else {
        throw Exception("Gagal: ${response.statusCode} - ${response.body}");
      }

    } catch (e) {
      debugPrint("❌ Error API: $e");
      if (mounted) {
        Navigator.pop(context); // Tutup Dialog jika error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Gagal menganalisis: ${e.toString().replaceAll('Exception: ', '')}"),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  // ================== DIALOG PREVIEW ==================
  void _showPreviewDialog() {
    // Validasi input
    if (_jawabanUser.length < _daftarPertanyaan.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Mohon jawab semua pertanyaan terlebih dahulu!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            bool isLoading = false;

            void updateLoading(bool value) {
              setStateDialog(() {
                isLoading = value;
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text("Konfirmasi", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
              content: SizedBox(
                width: double.maxFinite,
                child: isLoading
                    ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: primary),
                    const SizedBox(height: 20),
                    const Text("Sedang menganalisis...", textAlign: TextAlign.center),
                    const SizedBox(height: 5),
                    const Text("(Mohon tunggu, AI sedang bekerja)", style: TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
                  ],
                )
                    : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSectionHeader("Foto yang dikirim"),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _buildImagePreview(widget.imgKonjungtiva, "Mata"),
                          const SizedBox(width: 10),
                          _buildImagePreview(widget.imgKuku, "Kuku"),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildSectionHeader("Jawaban Gejala"),
                      const SizedBox(height: 10),
                      ..._daftarPertanyaan.map((q) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text(q['pertanyaan'], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: Colors.grey[700]))),
                              Text(_jawabanUser[q['id']] ?? "-", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              actions: isLoading
                  ? []
                  : [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Batal", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _processToApi(updateLoading),
                  child: const Text("Analisis Sekarang", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.only(bottom: 5),
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[300]!, width: 1)),
      ),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }

  Widget _buildImagePreview(XFile? image, String label) {
    return Expanded(
      child: Column(
        children: [
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: image == null
                ? const Center(child: Icon(Icons.close, color: Colors.grey))
                : ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: kIsWeb
                  ? Image.network(image.path, fit: BoxFit.cover, width: double.infinity)
                  : Image.file(File(image.path), fit: BoxFit.cover, width: double.infinity),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  // ================== UI MAIN ==================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgSoft,
      appBar: AppBar(
        title: const Text("Kuesioner Gejala", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Banner Info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            color: const Color(0xFFFFF0F3),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Jawablah dengan jujur untuk hasil yang akurat.",
                    style: TextStyle(color: primary, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),

          // List Pertanyaan
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _daftarPertanyaan.length,
              separatorBuilder: (_, __) => const SizedBox(height: 15),
              itemBuilder: (_, i) => _buildQuestionCard(_daftarPertanyaan[i], i + 1),
            ),
          ),

          // Tombol Kirim
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -4))],
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 5,
              ),
              onPressed: _showPreviewDialog,
              child: const Text(
                  "Lihat Hasil Skrining",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> item, int number) {
    String id = item['id'];
    List<String> opsi = item['opsi'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5, offset: const Offset(0, 2))
          ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28, height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: primary.withOpacity(0.1), shape: BoxShape.circle),
                child: Text("$number", style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item['pertanyaan'],
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.3, color: Color(0xFF2D2D2D)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: opsi.map((o) {
              bool isSelected = _jawabanUser[id] == o;
              return GestureDetector(
                onTap: () => setState(() => _jawabanUser[id] = o),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                      color: isSelected ? primary : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? primary : Colors.grey[300]!,
                        width: isSelected ? 0 : 1,
                      ),
                      boxShadow: isSelected
                          ? [BoxShadow(color: primary.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 3))]
                          : []
                  ),
                  child: Text(
                    o,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey[700],
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}