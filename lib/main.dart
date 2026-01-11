import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart'; // 1. Wajib Import
import 'package:anemaware/screen/splash_screen.dart';
import 'package:anemaware/login/login.dart';
import 'package:anemaware/screen/homepage.dart';

// 2. Main harus ASYNC
Future<void> main() async {
  // 3. Wajib baris ini
  WidgetsFlutterBinding.ensureInitialized();

  // 4. Inisialisasi Firebase
  try {
    await Firebase.initializeApp();
    print("✅ Firebase berhasil terhubung!");
  } catch (e) {
    print("❌ Firebase Gagal: $e");
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AnemAware',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD63A63)),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const Login(),
        '/home': (context) => const HomePage(),
      },
    );
  }
}