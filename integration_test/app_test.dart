import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import halaman
import 'package:anemaware/main.dart' as app;
import 'package:anemaware/login/login.dart';
import 'package:anemaware/register/register.dart';
import 'package:anemaware/screen/homepage.dart'; // Import HomePage

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // --- FUNGSI RESET: PEMBERSIH DATA ---
  Future<void> clearUserData() async {
    // 1. Hapus Secure Storage
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );
    await secureStorage.deleteAll();

    // 2. Hapus SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  setUp(() async {
    await clearUserData();
  });

  // --- FUNGSI BANTUAN: FORCE LOGOUT ---
  // Jika aplikasi nyasar ke Home, fungsi ini akan memaksa logout
  Future<void> ensureOnLoginPage(WidgetTester tester) async {
    // Tunggu transisi splash screen selesai (4 detik aman)
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // Cek apakah kita ada di HomePage?
    if (find.byType(HomePage).evaluate().isNotEmpty) {
      debugPrint("⚠️ Terdeteksi masih Login. Melakukan Logout Paksa...");

      // 1. Klik Tab Profile (Icon User di pojok kanan bawah navbar)
      // Kita cari gambar icon profile berdasarkan asset path yang ada di homepage.dart
      final profileTab = find.widgetWithImage(
          GestureDetector,
          const AssetImage('assets/navigasi/solar_user-outline.png')
      );

      // Jika widgetWithImage susah ditemukan, coba cari Image-nya langsung lalu tap
      if (profileTab.evaluate().isNotEmpty) {
        await tester.tap(profileTab);
      } else {
        // Fallback: Tap area kanan bawah layar (lokasi tab profile)
        await tester.tapAt(const Offset(350, 750));
      }

      await tester.pumpAndSettle();

      // 2. Klik Tombol "Keluar Akun"
      final logoutBtn = find.text("Keluar Akun");
      if (logoutBtn.evaluate().isNotEmpty) {
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle(); // Tunggu dialog muncul

        // 3. Konfirmasi "Keluar" di Dialog
        // Cari tombol "Keluar" yang ada di dialog (bukan tombol menu sebelumnya)
        final confirmLogout = find.widgetWithText(ElevatedButton, "Keluar");
        await tester.tap(confirmLogout);
        await tester.pumpAndSettle(); // Tunggu navigasi ke Login
      }
    }

    // Pastikan sekarang sudah di Login Page
    expect(find.byType(Login), findsOneWidget, reason: "Gagal kembali ke halaman Login");
  }

  group('End-to-End AnemAware App Testing', () {

    // =========================================================================
    // SKENARIO 1: Validasi Register
    // =========================================================================
    testWidgets('Gagal Register jika password tidak cocok', (WidgetTester tester) async {
      app.main();
      await ensureOnLoginPage(tester);

      // 1. Navigasi ke Register
      final registerLink = find.text('Register');
      await tester.tap(registerLink);
      await tester.pumpAndSettle();

      expect(find.byType(Register), findsOneWidget);

      // 2. Isi Form
      await tester.enterText(find.widgetWithText(TextField, 'Nama Lengkap'), 'Tes User');
      await tester.enterText(find.widgetWithText(TextField, 'Email'), 'tes@email.com');
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'password123');
      await tester.enterText(find.widgetWithText(TextField, 'Konfirmasi Password'), '12345678');

      // 3. Submit
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      final registerBtn = find.text('Register').last;
      await tester.tap(registerBtn);
      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi password tidak cocok!'), findsOneWidget);
    });

    // =========================================================================
    // SKENARIO 2: Navigasi
    // =========================================================================
    testWidgets('Navigasi Bolak-balik Login ke Register Berhasil', (WidgetTester tester) async {
      app.main();
      await ensureOnLoginPage(tester);

      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.byType(Register), findsOneWidget);

      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.byType(Login), findsOneWidget);
    });

    // =========================================================================
    // SKENARIO 3: Login Gagal
    // =========================================================================
    testWidgets('Login Gagal dengan akun tidak terdaftar menampilkan Error', (WidgetTester tester) async {
      app.main();
      await ensureOnLoginPage(tester);

      // 1. Input Email Salah
      await tester.enterText(find.widgetWithText(TextField, 'Email'), 'ngawur@test.com');
      await tester.enterText(find.widgetWithText(TextField, 'Password'), '123456');

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      // 2. Klik Login
      final loginBtn = find.text('Login');
      await tester.tap(loginBtn);

      // 3. Tunggu respon API (2 detik cukup, jangan pumpAndSettle)
      await tester.pump(const Duration(seconds: 2));

      // 4. Verifikasi Error
      expect(find.byType(SnackBar), findsOneWidget);
    });

  });
}