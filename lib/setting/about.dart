import 'package:flutter/material.dart';

class About extends StatelessWidget {
  const About({super.key});

  final Color primaryPink = const Color(0xFFD63A63);
  final Color softPink = const Color(0xFFFF8FA3);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Header
              Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: primaryPink),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'About AnemAware',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: primaryPink,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Logo
              Center(
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: softPink.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Image.asset(
                    'assets/navigasi/logoooo.png',
                    width: 130,
                    height: 130,
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Section Card
              _buildSectionCard(
                title: "Tentang Aplikasi",
                content:
                "AnemAware adalah Sistem Pencegahan dan Penanganan Risiko Anemia yang dirancang khusus untuk Remaja Putri. "
                    "Aplikasi ini membantu mendeteksi risiko anemia secara dini melalui analisis AI berbasis gambar dan form gejala.",
              ),

              const SizedBox(height: 25),

              _buildSectionCard(
                title: "Misi Utama",
                content:
                "Meningkatkan kesadaran remaja putri terkait risiko anemia, menyediakan alat skrining cepat dan praktis, "
                    "serta memberikan edukasi kesehatan yang akurat dan mudah dipahami.",
              ),

              const SizedBox(height: 25),

              // Features
              Text(
                "Fitur Utama",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryPink,
                ),
              ),

              const SizedBox(height: 20),

              _buildFeature(
                number: "1",
                title: "Skrining Risiko Anemia",
                content:
                "Memprediksi kategori risiko anemia (Normal, Ringan, Sedang, Berat) dengan menggabungkan analisis AI dan form gejala.",
              ),

              const SizedBox(height: 15),

              _buildFeature(
                number: "2",
                title: "Riwayat & Unduh PDF",
                content:
                "Semua hasil skrining tersimpan otomatis dan dapat diunduh dalam bentuk PDF untuk dibawa ke tenaga kesehatan.",
              ),

              const SizedBox(height: 15),

              _buildFeature(
                number: "3",
                title: "Chatbot & Konsultasi Dokter",
                content:
                "Menyediakan Chatbot, Tanya Dokter Anonim, dan tombol WhatsApp untuk konsultasi langsung.",
              ),

              const SizedBox(height: 15),

              _buildFeature(
                number: "4",
                title: "Konten Edukasi",
                content:
                "Berisi edukasi singkat seputar anemia, nutrisi, dan kesehatan remaja putri.",
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------
  // CARD BUILDER
  // --------------------------
  Widget _buildSectionCard({required String title, required String content}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: softPink.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.pink.shade100.withOpacity(0.2),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              color: primaryPink,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            content,
            textAlign: TextAlign.justify,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------
  // FEATURE BUILDER
  // --------------------------
  Widget _buildFeature({required String number, required String title, required String content}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$number. $title",
          style: TextStyle(
            fontSize: 16,
            color: primaryPink,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          content,
          textAlign: TextAlign.justify,
          style: const TextStyle(
            fontSize: 14,
            height: 1.6,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
