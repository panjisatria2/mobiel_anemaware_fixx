import 'dart:io';
import 'package:flutter/foundation.dart'; // Untuk kIsWeb
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Pastikan import ini sesuai dengan lokasi file Pertanyaan kamu
import '../skrining/pertanyaan.dart';

class Inputgambar extends StatefulWidget {
  const Inputgambar({super.key});

  @override
  State<Inputgambar> createState() => _InputgambarState();
}

class _InputgambarState extends State<Inputgambar> {
  // 🎨 COLORS PALETTE
  final Color primaryPink = const Color(0xFFD63A63);
  final Color bgSoft = const Color(0xFFFDF5F7);
  final Color textDark = const Color(0xFF2D2D2D);

  // 📷 STATE GAMBAR
  XFile? _imageKonjungtiva;
  XFile? _imageKuku;
  final ImagePicker _picker = ImagePicker();

  // Logic: Minimal salah satu harus ada agar bisa lanjut
  bool get _isValid => _imageKonjungtiva != null || _imageKuku != null;

  // ================== LOGIC GAMBAR ==================

  // Fungsi ambil gambar (dengan kompresi biar cepat upload ke Flask)
  Future<void> _pickImage(ImageSource source, String type) async {
    Navigator.pop(context); // Tutup modal bottom sheet
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 50, // Kompresi kualitas 50%
        maxWidth: 600,    // Resize lebar maks 600px
      );

      if (pickedFile == null) return;

      setState(() {
        if (type == 'konjungtiva') {
          _imageKonjungtiva = pickedFile;
        } else {
          _imageKuku = pickedFile;
        }
      });
    } catch (e) {
      debugPrint("Error: $e");
      _showSnackBar("Gagal mengambil gambar. Periksa izin kamera/galeri.");
    }
  }

  void _clearImage(String type) {
    setState(() {
      if (type == 'konjungtiva') {
        _imageKonjungtiva = null;
      } else {
        _imageKuku = null;
      }
    });
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // Menampilkan Pilihan (Kamera / Galeri)
  void _showPickerOptions(String type) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera, color: Colors.blue),
                title: const Text('Ambil Foto (Kamera)'),
                onTap: () => _pickImage(ImageSource.camera, type),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.purple),
                title: const Text('Pilih dari Galeri'),
                onTap: () => _pickImage(ImageSource.gallery, type),
              ),
            ],
          ),
        );
      },
    );
  }

  // ================== UI BUILDER ==================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgSoft,
      appBar: AppBar(
        title: Text("Skrining Anemia", style: TextStyle(color: textDark, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: textDark),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTipsCard(),
                  const SizedBox(height: 25),

                  _buildSectionLabel("1. Foto Konjungtiva (Mata Bawah)"),
                  const SizedBox(height: 10),
                  _buildUploadArea(
                    type: 'konjungtiva',
                    image: _imageKonjungtiva,
                    hint: "Ketuk untuk foto mata",
                    icon: Icons.remove_red_eye,
                  ),

                  const SizedBox(height: 30),

                  _buildSectionLabel("2. Foto Kuku Jari Tangan"),
                  const SizedBox(height: 10),
                  _buildUploadArea(
                    type: 'kuku',
                    image: _imageKuku,
                    hint: "Ketuk untuk foto kuku",
                    icon: Icons.back_hand,
                  ),

                  // Spacer agar tidak tertutup tombol bawah
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),

          // TOMBOL LANJUT (FIXED DI BAWAH)
          _buildBottomButton(),
        ],
      ),
    );
  }

  Widget _buildTipsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E1), // Kuning lembut
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Icon(Icons.lightbulb, color: Colors.orange, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              "Tips: Gunakan pencahayaan yang cukup. Tarik sedikit kelopak mata bawah untuk memperlihatkan konjungtiva.",
              style: TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textDark),
    );
  }

  Widget _buildUploadArea({
    required String type,
    required XFile? image,
    required String hint,
    required IconData icon,
  }) {
    bool hasImage = image != null;

    return GestureDetector(
      onTap: () {
        if (!hasImage) _showPickerOptions(type);
      },
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: hasImage
              ? Border.all(color: primaryPink, width: 2)
              : Border.all(color: Colors.grey.shade300, width: 1.5), // Efek border
          boxShadow: [
            if(hasImage)
              BoxShadow(color: primaryPink.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 4))
          ],
        ),
        child: hasImage
            ? Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: kIsWeb
                  ? Image.network(image.path, fit: BoxFit.cover)
                  : Image.file(File(image.path), fit: BoxFit.cover),
            ),
            // Tombol Hapus & Ganti
            Positioned(
              top: 10,
              right: 10,
              child: Row(
                children: [
                  // Tombol Ganti (Pensil)
                  GestureDetector(
                    onTap: () => _showPickerOptions(type),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.edit, size: 18, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Tombol Hapus (Sampah)
                  GestureDetector(
                    onTap: () => _clearImage(type),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.delete, size: 18, color: Colors.red),
                    ),
                  ),
                ],
              ),
            )
          ],
        )
            : Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryPink.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: primaryPink),
            ),
            const SizedBox(height: 12),
            Text(hint, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text("(Kamera / Galeri)", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: _isValid
              ? () {
            // Navigasi mengirim data gambar ke halaman Pertanyaan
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
              : null, // Disable jika belum valid
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryPink,
            disabledBackgroundColor: Colors.grey[300], // Warna saat disable
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: _isValid ? 4 : 0,
          ),
          child: Text(
            "Lanjut Kuesioner",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _isValid ? Colors.white : Colors.grey[500],
            ),
          ),
        ),
      ),
    );
  }
}