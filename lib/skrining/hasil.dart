import 'package:flutter/material.dart';
import 'package:anemaware/screen/homepage.dart';
import 'package:anemaware/setting/riwayat.dart';

class Hasil extends StatelessWidget {
  // Menerima data hasil dari API (hb, risk, score, dll)
  final Map<String, dynamic>? resultData;

  const Hasil({
    super.key,
    this.resultData, // Constructor dibuat nullable agar tidak error jika dibuka manual
  });

  @override
  Widget build(BuildContext context) {
    // 1. Ekstrak data dari Map (dengan nilai default jika null)
    final data = resultData ?? {};
    final String risk = data['risk'] ?? 'TIDAK DIKETAHUI';
    final double hb = (data['hb'] ?? 0).toDouble();
    final double score = (data['score'] ?? 0).toDouble();

    // 2. Tentukan Warna & Pesan berdasarkan Level Risiko
    Color statusColor;
    String message;
    String titleText;

    if (risk == "TINGGI") {
      statusColor = Colors.red;
      titleText = "Risiko Tinggi";
      message = "Terdeteksi risiko tinggi anemia. Prediksi Hb anda rendah ($hb). Segera konsultasikan ke dokter untuk pemeriksaan lebih lanjut.";
    } else if (risk == "SEDANG") {
      statusColor = Colors.orange;
      titleText = "Risiko Sedang";
      message = "Ada indikasi gejala anemia ringan. Perbaiki pola makan dan istirahat yang cukup.";
    } else if (risk == "NORMAL" || risk == "RENDAH") {
      statusColor = Colors.green;
      titleText = "Normal";
      message = "Hasil skrining anda normal. Pertahankan gaya hidup sehat anda!";
    } else {
      statusColor = Colors.grey;
      titleText = risk;
      message = "Silakan lakukan skrining ulang.";
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: statusColor, // Warna border mengikuti status
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: statusColor.withOpacity(0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon Status
                  Icon(
                    risk == "NORMAL" ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                    size: 80,
                    color: statusColor,
                  ),
                  const SizedBox(height: 20),

                  // Judul Status (NORMAL / TINGGI)
                  Text(
                    titleText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Menampilkan Data Teknis (Hb & Score)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Text("Prediksi Hb: $hb g/dL",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text("Skor Gejala: ${score.toStringAsFixed(1)}%",
                            style: const TextStyle(fontSize: 14, color: Colors.black54)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Deskripsi Hasil
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    "Note : Hasil ini merupakan prediksi awal AI. Tetap lakukan pemeriksaan medis (Lab) untuk hasil yang akurat.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Tombol
                  Column( // Ganti row jadi column biar aman di layar kecil, atau wrap
                    children: [
                      // Tombol Lihat Riwayat
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const Riwayat(),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity, // Full width agar rapi
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: const Color(0xFFC6285A), width: 1.5),
                            borderRadius: BorderRadius.circular(40),
                          ),
                          child: const Center(
                            child: Text(
                              "Lihat Rekam Medis",
                              style: TextStyle(
                                color: Color(0xFFC6285A),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // Tombol Selesai (Home)
                      GestureDetector(
                        onTap: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const HomePage(),
                            ),
                                (route) => false,
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                              color: const Color(0xFFC6285A),
                              borderRadius: BorderRadius.circular(40),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFC6285A).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                          ),
                          child: const Center(
                            child: Text(
                              "Selesai",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}