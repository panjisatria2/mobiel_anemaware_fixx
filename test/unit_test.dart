import 'package:flutter_test/flutter_test.dart';
import 'package:anemaware/service/api_config.dart';

// --- VALIDATOR LOGIC (Simulasi logika yang ada di app) ---
class Validator {
  static bool isValidEmail(String email) => RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  static bool isStrongPassword(String password) => password.length >= 6;
  static int convertAnswerToInt(String answer) {
    switch (answer) {
      case "Tidak": return 0;
      case "Kadang": return 1;
      case "Sering": return 2;
      default: return 0;
    }
  }
}

void main() {
  group('Unit Tests (5 Items)', () {
    // 1. Cek Konfigurasi Base URL
    test('1. ApiConfig BaseUrl should not be empty', () {
      expect(ApiConfig.baseUrl, isNotEmpty);
    });

    // 2. Validasi Email Benar
    test('2. Should validate correct email format', () {
      expect(Validator.isValidEmail('user@test.com'), true);
    });

    // 3. Validasi Email Salah
    test('3. Should invalidate wrong email format', () {
      expect(Validator.isValidEmail('user-tanpa-domain'), false);
    });

    // 4. Validasi Keamanan Password
    test('4. Password must be at least 6 chars', () {
      expect(Validator.isStrongPassword('pass123'), true);
      expect(Validator.isStrongPassword('123'), false); // Harap false
    });

    // 5. Logika Konversi Jawaban Skrining
    test('5. Screening answer conversion logic', () {
      expect(Validator.convertAnswerToInt('Tidak'), 0);
      expect(Validator.convertAnswerToInt('Sering'), 2);
    });
  });
}
