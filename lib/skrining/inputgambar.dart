import 'dart:io';
import 'package:flutter/foundation.dart'; // Untuk kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../skrining/pertanyaan.dart';

class Inputgambar extends StatefulWidget {
  const Inputgambar({super.key});

  @override
  State<Inputgambar> createState() => _InputgambarState();
}

class _InputgambarState extends State<Inputgambar> {
  // GANTI File JADI XFile AGAR SUPPORT WEB
  XFile? _imageKonjungtiva;
  XFile? _imageKuku;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source, String type) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 50,
      );

      if (pickedFile != null) {
        setState(() {
          if (type == 'konjungtiva') {
            _imageKonjungtiva = pickedFile; // Langsung simpan XFile
          } else {
            _imageKuku = pickedFile;
          }
        });
      }
    } catch (e) {
      debugPrint("Error mengambil gambar: $e");
    }
  }

  bool get _isValid => _imageKonjungtiva != null || _imageKuku != null;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFFD63A63);
    const disabledColor = Colors.grey;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: Text(
                  "Input Gambar Konjungtiva atau Kuku",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 30),

              // 1. KONJUNGTIVA
              const Text("Konjungtiva (Mata Bawah) :", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              _buildImagePreview(_imageKonjungtiva, Icons.remove_red_eye_outlined),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _pinkButton("Kamera", primary, () => _pickImage(ImageSource.camera, 'konjungtiva')),
                  const SizedBox(width: 20),
                  _pinkButton("Galeri", primary, () => _pickImage(ImageSource.gallery, 'konjungtiva')),
                ],
              ),

              const SizedBox(height: 40),

              // 2. KUKU
              const Text("Kuku Jari Tangan :", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              _buildImagePreview(_imageKuku, Icons.back_hand_outlined),

              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _pinkButton("Kamera", primary, () => _pickImage(ImageSource.camera, 'kuku')),
                  const SizedBox(width: 20),
                  _pinkButton("Galeri", primary, () => _pickImage(ImageSource.gallery, 'kuku')),
                ],
              ),

              const SizedBox(height: 50),

              Center(
                child: GestureDetector(
                  onTap: _isValid
                      ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => Pertanyaan(
                          imgKonjungtiva: _imageKonjungtiva,
                          imgKuku: _imageKuku,
                        ),
                      ),
                    );
                  }
                      : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Harap masukkan minimal satu foto!")),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                    decoration: BoxDecoration(
                      color: _isValid ? primary : disabledColor,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: const Center(
                      child: Text("Lanjut ke Kuesioner", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // WIDGET BARU: Menangani tampilan gambar di Web vs HP
  Widget _buildImagePreview(XFile? image, IconData icon) {
    const primary = Color(0xFFD63A63);

    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(color: primary, width: 1.5),
        borderRadius: BorderRadius.circular(18),
        color: Colors.grey[50],
      ),
      child: image != null
          ? ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: kIsWeb
            ? Image.network(image.path, fit: BoxFit.cover) // Web pakai Network (Blob URL)
            : Image.file(File(image.path), fit: BoxFit.cover), // HP pakai File
      )
          : Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 50, color: Colors.grey),
          const SizedBox(height: 8),
          const Text("Belum ada foto", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _pinkButton(String text, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(50)),
        child: Row(
          children: [
            Icon(text == "Kamera" ? Icons.camera_alt : Icons.photo_library, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}