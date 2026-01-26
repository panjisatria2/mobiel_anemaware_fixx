import 'package:flutter_test/flutter_test.dart';
import 'package:anemaware/service/api_config.dart';
int convertAnswerToInt(String answer) {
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

// Validator sederhana untuk fungsi lain
class Validator {
  static bool isValidEmail(String email) => RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  static bool isStrongPassword(String password) => password.length >= 6;
}


void main() {
  // --- KELOMPOK PENGUJIAN UNIT ---
  group('Pengujian Unit Logika Aplikasi', () {

    test('1. ApiConfig BaseUrl tidak boleh kosong', () {
      expect(ApiConfig.baseUrl, isNotEmpty, reason: "URL API harus terdefinisi");
    });

    // 2. Uji Validasi Email
    group('2. Validasi Format Email', () {
      test('Harus mengembalikan true untuk email yang valid', () {
        expect(Validator.isValidEmail('user@test.com'), isTrue);
        expect(Validator.isValidEmail('test.user@company.co.id'), isTrue);
      });

      test('Harus mengembalikan false untuk email yang tidak valid', () {
        expect(Validator.isValidEmail('user-tanpa-domain'), isFalse);
        expect(Validator.isValidEmail('user@'), isFalse);
        expect(Validator.isValidEmail('user@domain'), isFalse);
      });
    });

    // 3. Uji Validasi Password
    group('3. Validasi Kekuatan Password', () {
      test('Harus mengembalikan true untuk password yang kuat (>= 6 karakter)', () {
        expect(Validator.isStrongPassword('pass123'), isTrue);
        expect(Validator.isStrongPassword('123456'), isTrue);
      });

      test('Harus mengembalikan false untuk password yang lemah (< 6 karakter)', () {
        expect(Validator.isStrongPassword('123'), isFalse, reason: "Password terlalu pendek");
        expect(Validator.isStrongPassword(''), isFalse, reason: "Password tidak boleh kosong");
      });
    });

    group('4. Pengujian Detail Logika Konversi Jawaban Skrining', () {
      test('Harus mengembalikan 0 untuk jawaban "Tidak"', () {
        expect(convertAnswerToInt('Tidak'), 0);
      });

      test('Harus mengembalikan 1 untuk jawaban "Kadang", "Jarang", dan sejenisnya', () {
        expect(convertAnswerToInt('Kadang'), 1);
        expect(convertAnswerToInt('Hari 1-2 saja'), 1);
        expect(convertAnswerToInt('Jarang'), 1);
      });

      test('Harus mengembalikan 2 untuk jawaban "Sering", "Selalu", dan sejenisnya', () {
        expect(convertAnswerToInt('Sering'), 2);
        expect(convertAnswerToInt('Terlihat Jelas'), 2);
        expect(convertAnswerToInt('Tiap Haid'), 2);
        expect(convertAnswerToInt('Selalu'), 2);
      });

      test('Harus mengembalikan 0 untuk jawaban yang tidak dikenal atau default', () {
        expect(convertAnswerToInt(''), 0, reason: "String kosong harus default ke 0");
        expect(convertAnswerToInt('Mungkin'), 0, reason: "Input tidak dikenal harus default ke 0");
      });
    });
  });
}