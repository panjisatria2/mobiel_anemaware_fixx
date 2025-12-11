import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart'; // Import kIsWeb
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart'; // Import XFile

import 'package:anemaware/skrining/hasil.dart';
import '../service/api_config.dart'; // Sesuaikan path ini jika berbeda

class Pertanyaan extends StatefulWidget {
  // GANTI File JADI XFile AGAR SUPPORT WEB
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
  final Color primary = const Color(0xFFD63A63);
  bool _isSending = false;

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

  int _convertAnswerToInt(String answer) {
    switch (answer) {
      case "Tidak": case "Tidak pernah": return 0;
      case "Kadang": case "Terkadang": case "Hari 1-2 saja": case "Jarang": return 1;
      case "Sering": case "Hampir setiap hari": case "Terlihat Jelas": case "Tiap Haid": case "Selalu": return 2;
      default: return 0;
    }
  }

  void _submitSkrining() {
    if (_jawabanUser.length < _daftarPertanyaan.length) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mohon jawab semua pertanyaan!"), backgroundColor: Colors.red));
      return;
    }
    _showPreviewDialog();
  }

  Future<void> _processToApi() async {
    setState(() { _isSending = true; });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) throw Exception("Token tidak ditemukan.");

      var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.skrining));
      request.headers['Authorization'] = 'Bearer $token';

      // --- LOGIKA UPLOAD GAMBAR (WEB vs HP) ---
      if (widget.imgKonjungtiva != null) {
        if (kIsWeb) {
          // Web: Baca sebagai Bytes
          var bytes = await widget.imgKonjungtiva!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('eye_image', bytes, filename: 'eye.jpg'));
        } else {
          // HP: Baca dari Path
          request.files.add(await http.MultipartFile.fromPath('eye_image', widget.imgKonjungtiva!.path));
        }
      }

      if (widget.imgKuku != null) {
        if (kIsWeb) {
          var bytes = await widget.imgKuku!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('nail_image', bytes, filename: 'nail.jpg'));
        } else {
          request.files.add(await http.MultipartFile.fromPath('nail_image', widget.imgKuku!.path));
        }
      }

      Map<String, int> symptomsMap = {};
      _jawabanUser.forEach((key, value) {
        symptomsMap[key] = _convertAnswerToInt(value);
      });

      request.fields['symptoms'] = jsonEncode(symptomsMap);

      print("Mengirim data...");
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      print("Status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final resultData = body['data'];
        if (mounted) {
          Navigator.pop(context); // Tutup dialog
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => Hasil(resultData: resultData)));
        }
      } else {
        throw Exception("Gagal analisis: ${response.body}");
      }

    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() { _isSending = false; });
    }
  }

  void _showPreviewDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        if (_isSending) {
          return const AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [CircularProgressIndicator(color: Color(0xFFD63A63)), SizedBox(height: 20), Text("Sedang menganalisis...")],
            ),
          );
        }

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text("Konfirmasi", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.imgKonjungtiva != null || widget.imgKuku != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.imgKonjungtiva != null)
                          Expanded(child: _buildPreviewImage(widget.imgKonjungtiva!, "Mata")),
                        if (widget.imgKonjungtiva != null && widget.imgKuku != null)
                          const SizedBox(width: 10),
                        if (widget.imgKuku != null)
                          Expanded(child: _buildPreviewImage(widget.imgKuku!, "Kuku")),
                      ],
                    ),
                    const Divider(height: 30),
                  ],
                  ..._daftarPertanyaan.map((item) {
                    String id = item['id'];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(item['pertanyaan'], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
                          Text(_jawabanUser[id] ?? "-", style: TextStyle(fontWeight: FontWeight.bold, color: primary, fontSize: 13)),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
          actions: [
            OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primary),
              onPressed: _processToApi,
              child: const Text("Analisis Sekarang", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // Widget Helper untuk Preview Gambar (Web/Mobile)
  Widget _buildPreviewImage(XFile image, String label) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: kIsWeb
              ? Image.network(image.path, height: 80, fit: BoxFit.cover) // Web
              : Image.file(File(image.path), height: 80, fit: BoxFit.cover), // Mobile
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: const Text("Kuesioner Gejala", style: TextStyle(color: Colors.black)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 20),
                itemCount: _daftarPertanyaan.length,
                separatorBuilder: (context, index) => const SizedBox(height: 30),
                itemBuilder: (context, index) => _buildPertanyaanItem(_daftarPertanyaan[index]),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(25),
              child: GestureDetector(
                onTap: _submitSkrining,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(50)),
                  child: const Center(child: Text("Lihat Hasil Skrining", style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w600))),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPertanyaanItem(Map<String, dynamic> item) {
    String id = item['id'];
    List<String> opsiList = item['opsi'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(item['pertanyaan'], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500, color: Color(0xFF4A4A4A))),
        const SizedBox(height: 15),
        Wrap(
          spacing: 20, runSpacing: 10,
          children: opsiList.map((opsi) {
            bool isSelected = _jawabanUser[id] == opsi;
            return GestureDetector(
              onTap: () => setState(() => _jawabanUser[id] = opsi),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(
                      border: Border.all(color: isSelected ? primary : Colors.grey.shade400, width: 2),
                      borderRadius: BorderRadius.circular(6),
                      color: isSelected ? primary : Colors.transparent,
                    ),
                    child: isSelected ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 8),
                  Text(opsi, style: TextStyle(fontSize: 15, color: isSelected ? primary : const Color(0xFF6E7C7C), fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}