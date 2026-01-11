import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../login/login.dart';
import 'homepage.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeCheck();
  }

  Future<void> _initializeCheck() async {
    // 1. Definisikan durasi minimal splash screen (misal 3 detik)
    final durationFuture = Future.delayed(const Duration(seconds: 3));

    // 2. Definisikan proses cek token
    final tokenCheckFuture = _checkToken();

    // 3. Jalankan keduanya secara PARALEL (User menunggu maksimal 3 detik, bukan 3 detik + waktu loading)
    // List results akan berisi hasil dari kedua future
    final results = await Future.wait([durationFuture, tokenCheckFuture]);

    if (!mounted) return;

    // Ambil hasil cek token (index 1 karena urutan di list di atas)
    final bool hasValidToken = results[1] as bool;

    // 4. Navigasi
    if (hasValidToken) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
      );
    }
  }

  // Fungsi terpisah agar lebih rapi
  Future<bool> _checkToken() async {
    try {
      // Opsi tambahan untuk Android agar lebih stabil
      const secureStorage = FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      
      final String? token = await secureStorage.read(key: 'auth_token');

      // Cukup cek token saja, tidak perlu SharedPreferences boolean lagi
      if (token != null && token.isNotEmpty) {
        // Opsional: Di sini bisa tambah logika cek expiry token jika formatnya JWT
        return true; 
      }
      return false;
    } catch (e) {
      // Jika ada error baca storage, anggap belum login
      debugPrint("Error reading token: $e");
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Warna pink ini cocok dengan tema Anemia/Darah
      backgroundColor: const Color(0xFFD67B89), 
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Pastikan aset sudah didaftarkan di pubspec.yaml
            Image.asset('assets/navigasi/logoooo.png', width: 200, height: 200),
            const SizedBox(height: 25),
            // Loading indicator putih agar kontras
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}