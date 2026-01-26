import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Import halaman yang akan dites
// Pastikan package name 'anemaware' sesuai dengan pubspec.yaml kamu
import 'package:anemaware/setting/about.dart';
import 'package:anemaware/register/register.dart';

void main() {
  // ==========================================================
  // TEST GROUP 1: HALAMAN ABOUT (Tentang Aplikasi)
  // ==========================================================

  // TEST 1: Cek apakah Judul Halaman muncul dengan benar
  testWidgets('Halaman About harus memuat judul "About AnemAware"', (WidgetTester tester) async {
    // 1. Render halaman About ke dalam lingkungan tes
    await tester.pumpWidget(const MaterialApp(home: About()));

    // 2. Cari widget Text yang berisi 'About AnemAware'
    final titleFinder = find.text('About AnemAware');

    // 3. Verifikasi bahwa teks tersebut ditemukan tepat 1 kali
    expect(titleFinder, findsOneWidget);
  });

  // TEST 2: Cek apakah Tombol Kembali (Back Button) tersedia
  testWidgets('Halaman About harus memiliki tombol kembali', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: About()));

    // Cari Icon arrow_back_ios_new (icon yang kamu gunakan di file about.dart)
    final backButtonFinder = find.byIcon(Icons.arrow_back_ios_new);

    expect(backButtonFinder, findsOneWidget);
  });

  // ==========================================================
  // TEST GROUP 2: HALAMAN REGISTER (Pendaftaran)
  // ==========================================================

  // TEST 3: Cek apakah Judul "Daftar Akun" muncul
  testWidgets('Halaman Register harus memuat judul "Daftar Akun"', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Register()));

    // Cari text 'Daftar Akun'
    expect(find.text('Daftar Akun'), findsOneWidget);
  });

  // TEST 4: Cek keberadaan kolom input "Nama Lengkap"
  testWidgets('Halaman Register harus memiliki input Nama Lengkap', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Register()));

    // Cari TextField melalui hint text-nya
    // Hint text "Nama Lengkap" biasanya ada di dalam widget Text di tree widget
    expect(find.text('Nama Lengkap'), findsOneWidget);
  });

  // TEST 5: Cek keberadaan Tombol "Register"
  testWidgets('Halaman Register harus memiliki tombol Register', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Register()));

    // Cari Text 'Register' yang ada di dalam tombol
    // Note: Pastikan tidak tertukar dengan teks lain.
    // Di file register.dart kamu, teks tombolnya adalah 'Register'.
    expect(find.text('Register'), findsOneWidget);
  });
}