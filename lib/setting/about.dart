import 'package:flutter/material.dart';

class About extends StatelessWidget {
  const About({super.key});

  // Color Palette
  final Color primaryPink = const Color(0xFFD63A63);
  final Color softPink = const Color(0xFFFF8FA3);
  final Color backgroundWhite = const Color(0xFFFAFAFA); // Sedikit off-white agar card menonjol

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundWhite,
      appBar: AppBar(
        backgroundColor: Color(0xFFFFF4F6),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: primaryPink),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'About AnemAware',
          style: TextStyle(
            color: primaryPink,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),

              // 1. Logo Section dengan Styling Baru
              _buildLogoSection(),

              const SizedBox(height: 30),

              // 2. Info Cards (Tentang & Misi)
              _buildInfoCard(
                title: "Tentang Aplikasi",
                content:
                "AnemAware adalah Sistem Pencegahan dan Penanganan Risiko Anemia yang dirancang khusus untuk Remaja Putri. Aplikasi ini membantu mendeteksi risiko anemia secara dini melalui analisis AI berbasis gambar dan form gejala.",
                icon: Icons.info_outline_rounded,
              ),

              const SizedBox(height: 16),

              _buildInfoCard(
                title: "Misi Utama",
                content:
                "Meningkatkan kesadaran remaja putri terkait risiko anemia, menyediakan alat skrining cepat dan praktis, serta memberikan edukasi kesehatan yang akurat.",
                icon: Icons.flag_rounded,
              ),

              const SizedBox(height: 30),

              // 3. Section Title Fitur
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Fitur Unggulan",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 4. Feature List dengan Icons
              _buildFeatureItem(
                icon: Icons.health_and_safety_rounded,
                title: "Skrining Risiko Anemia",
                content: "Prediksi risiko (Normal s/d Berat) via AI & Gejala.",
              ),
              _buildFeatureItem(
                icon: Icons.message_sharp,
                title: "Konsultasi",
                content: "Konsultasi via chat berbayar dengan Dokter.",
              ),
              _buildFeatureItem(
                icon: Icons.smart_toy_rounded,
                title: "Chatbot",
                content: "Tanya jawab dengan AI.",
              ),
              _buildFeatureItem(
                icon: Icons.menu_book_rounded,
                title: "Konten Edukasi",
                content: "Artikel nutrisi dan kesehatan remaja putri.",
              ),

              const SizedBox(height: 40),

              // 5. Footer / Version
              Text(
                "Versi 1.0.0",
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "© 2024 AnemAware Team",
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------
  // LOGO BUILDER
  // --------------------------
  Widget _buildLogoSection() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: softPink.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 5,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Image.asset(
            'assets/navigasi/logoooo.png',
            width: 100,
            height: 100,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "AnemAware",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: primaryPink,
            letterSpacing: 1.2,
          ),
        ),
        Text(
          "Cegah Anemia, Sehatkan Remaja",
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  // --------------------------
  // INFO CARD BUILDER
  // --------------------------
  Widget _buildInfoCard({required String title, required String content, required IconData icon}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: primaryPink, size: 24),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            content,
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------
  // FEATURE LIST BUILDER
  // --------------------------
  Widget _buildFeatureItem({required IconData icon, required String title, required String content}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryPink.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: primaryPink, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  content,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}