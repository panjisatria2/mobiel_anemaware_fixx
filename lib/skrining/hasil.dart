import 'package:flutter/material.dart';
import 'package:anemaware/screen/homepage.dart';
import 'package:anemaware/setting/riwayat.dart';

class Hasil extends StatelessWidget {
  final Map<String, dynamic>? resultData;

  const Hasil({
    super.key,
    this.resultData,
  });

  // Helper untuk parsing angka aman
  double _parseToDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    // ================= DATA PARSING =================
    final data = resultData ?? {};

    // Ambil data dengan aman
    String risk = data['risk']?.toString() ?? 'TIDAK DIKETAHUI';

    // Logic parsing Hb
    double hb = 0;
    if (data.containsKey('hb')) {
      hb = _parseToDouble(data['hb']);
    } else if (data['prediction'] != null && data['prediction']['hb'] != null) {
      hb = _parseToDouble(data['prediction']['hb']);
    } else if (data['hb_prediction'] != null) {
      hb = _parseToDouble(data['hb_prediction']);
    }

    // ================= THEME LOGIC =================
    Color statusColor;
    Color bgColor;
    String titleText;
    String subTitle;
    String recommendation;
    IconData statusIcon;

    // Normalisasi string risk
    String upperRisk = risk.toUpperCase();

    if (upperRisk.contains("TINGGI")) {
      statusColor = const Color(0xFFE53935); // Merah
      bgColor = const Color(0xFFFFEBEE);
      titleText = "Risiko Tinggi";
      subTitle = "Terdeteksi indikasi Anemia Berat";
      recommendation = "Hasil menunjukkan kadar Hb sangat rendah. Segera kunjungi dokter untuk pemeriksaan darah lengkap.";
      statusIcon = Icons.warning_rounded;
    } else if (upperRisk.contains("SEDANG")) {
      statusColor = const Color(0xFFFB8C00); // Orange
      bgColor = const Color(0xFFFFF3E0);
      titleText = "Risiko Sedang";
      subTitle = "Terdeteksi indikasi Anemia Ringan";
      recommendation = "Perbanyak konsumsi makanan kaya zat besi (bayam, daging merah) dan istirahat yang cukup.";
      statusIcon = Icons.info_outline_rounded;
    } else if (upperRisk.contains("NORMAL") || upperRisk.contains("RENDAH")) {
      statusColor = const Color(0xFF43A047); // Hijau
      bgColor = const Color(0xFFE8F5E9);
      titleText = "Normal";
      subTitle = "Tidak terdeteksi tanda Anemia";
      recommendation = "Kondisi fisik anda terlihat bugar. Pertahankan gaya hidup sehat dan pola makan anda!";
      statusIcon = Icons.check_circle_outline_rounded;
    } else {
      statusColor = Colors.grey;
      bgColor = Colors.grey[100]!;
      titleText = risk;
      subTitle = "Status tidak dikenali";
      recommendation = "Silakan lakukan skrining ulang.";
      statusIcon = Icons.help_outline_rounded;
    }

    // ================= UI BUILD =================
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Hasil Analisis AI", style: TextStyle(color: Colors.black)),
        backgroundColor: const Color(0xFFFFF4F6),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false, // Hilangkan tombol back default
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          children: [
            // 1. HEADER STATUS CARD
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Icon(statusIcon, size: 60, color: statusColor),
                  const SizedBox(height: 12),
                  Text(
                    titleText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: statusColor.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // 2. METRIK AI (Hb Saja)
            // Menggunakan Container full width
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey[200]!),
                boxShadow: [
                  BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 5))
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Label & Ikon
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.water_drop, color: Colors.redAccent, size: 24),
                          SizedBox(width: 8),
                          Text("Prediksi Hb", style: TextStyle(fontSize: 16, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      const Text("Hemoglobin Darah", style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),

                  // Nilai
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        hb > 0 ? hb.toStringAsFixed(1) : "-",
                        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                      ),
                      const Text("g/dL", style: TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // 3. REKOMENDASI DOKTER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Saran Kesehatan",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                  const SizedBox(height: 10),
                  Text(
                    recommendation,
                    style: TextStyle(fontSize: 14, height: 1.5, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // DISCLAIMER
            const Text(
              "Catatan: Hasil ini merupakan prediksi awal berbasis AI. Pemeriksaan laboratorium tetap diperlukan untuk diagnosis medis yang akurat.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
            ),

            const SizedBox(height: 40),

            // 4. ACTION BUTTONS
            GestureDetector(
              onTap: () {
                // Ke Riwayat (History)
                Navigator.push(context, MaterialPageRoute(builder: (_) => const Riwayat()));
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFD63A63), width: 1.5),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Center(
                  child: Text(
                    "Lihat Riwayat Saya",
                    style: TextStyle(color: Color(0xFFD63A63), fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            GestureDetector(
              onTap: () {
                // Reset ke Home (Tab Awal)
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const HomePage(initialIndex: 0)), // Balik ke Home tab 0
                      (_) => false,
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: const Color(0xFFD63A63),
                  borderRadius: BorderRadius.circular(50),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFFD63A63).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))
                  ],
                ),
                child: const Center(
                  child: Text(
                    "Selesai & Kembali ke Home",
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}