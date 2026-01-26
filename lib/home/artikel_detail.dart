import 'dart:convert';
import 'dart:ui'; // Diperlukan untuk ImageFilter (Blur)
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../service/api_config.dart';

class ArticleDetail extends StatefulWidget {
  final int articleId;
  final String? initialTitle;
  final String? initialImage;

  const ArticleDetail({
    super.key,
    required this.articleId,
    this.initialTitle,
    this.initialImage,
  });

  @override
  State<ArticleDetail> createState() => _ArticleDetailState();
}

class _ArticleDetailState extends State<ArticleDetail> {
  // 🎨 THEME COLORS
  final Color primaryPink = const Color(0xFFFF8FA3);
  final Color darkPink = const Color(0xFFD63A63);
  final Color textDark = const Color(0xFF2D2D2D);
  final Color textGrey = const Color(0xFF888888);

  bool _isLoading = true;
  Map<String, dynamic>? _articleData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchArticleDetail();
  }

  Future<void> _fetchArticleDetail() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/articles/${widget.articleId}'),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _articleData = body['data'];
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = "Gagal memuat (Status: ${response.statusCode})";
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = "Koneksi bermasalah.";
          _isLoading = false;
        });
      }
    }
  }

  // Fungsi untuk memperbaiki URL localhost di emulator Android
  String _fixImageUrl(String url) {
    if (url.contains('127.0.0.1') || url.contains('localhost')) {
      return url.replaceAll('localhost', '10.0.2.2').replaceAll('127.0.0.1', '10.0.2.2');
    }
    return url;
  }

  String _formatDate(String? rawDate) {
    if (rawDate == null) return "-";
    try {
      DateTime dt = DateTime.parse(rawDate);
      const months = ["Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"];
      return "${dt.day} ${months[dt.month - 1]} ${dt.year}";
    } catch (e) {
      return rawDate;
    }
  }

  // ✨ Hitung estimasi waktu baca
  String _calculateReadTime(String content) {
    final wordCount = content.split(RegExp(r'\s+')).length;
    final readTime = (wordCount / 200).ceil(); // Asumsi 200 kata per menit
    return "$readTime menit baca";
  }

  @override
  Widget build(BuildContext context) {
    final title = _articleData?['title'] ?? widget.initialTitle ?? "Memuat...";
    final imageUrl = _articleData?['image'] ?? widget.initialImage;
    final content = _articleData?['content'];
    final author = _articleData?['author'] ?? "Admin";
    // Ambil URL gambar author dari API
    final authorImageUrl = _articleData?['author_image'];
    final rawDate = _articleData?['created_at'];

    // Tag Handling
    final String tagsRaw = _articleData?['tags'] ?? "";
    final List<String> tagsList = tagsRaw.split(',').where((t) => t.trim().isNotEmpty).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ============================================
          // 1. HEADER MEWAH (GAMBAR + GRADASI)
          // ============================================
          SliverAppBar(
            expandedHeight: 320.0,
            pinned: true,
            stretch: true,
            backgroundColor: primaryPink,
            elevation: 0,
            leading: Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(50),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black87, size: 20),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl != null
                      ? Image.network(
                    _fixImageUrl(imageUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: Colors.grey[200]),
                  )
                      : Container(color: primaryPink.withOpacity(0.2)),
                  Positioned(
                    bottom: -1,
                    left: 0,
                    right: 0,
                    height: 100,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.05),
                            Colors.black.withOpacity(0.3),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ============================================
          // 2. ISI KONTEN (CARD MODERN)
          // ============================================
          SliverToBoxAdapter(
            child: Container(
              transform: Matrix4.translationValues(0.0, -30.0, 0.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(35)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // A. METADATA (TAGS & WAKTU BACA)
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: tagsList.map((tag) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [primaryPink.withOpacity(0.1), primaryPink.withOpacity(0.2)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: primaryPink.withOpacity(0.3)),
                              ),
                              child: Text(
                                tag.trim().toUpperCase(),
                                style: TextStyle(
                                  color: darkPink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            )).toList(),
                          ),
                        ),
                        if (content != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Row(
                              children: [
                                Icon(Icons.access_time_rounded, size: 14, color: textGrey),
                                const SizedBox(width: 4),
                                Text(
                                  _calculateReadTime(content),
                                  style: TextStyle(fontSize: 11, color: textGrey, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // B. JUDUL
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: textDark,
                        fontFamily: 'Roboto',
                        letterSpacing: -0.5,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // C. AUTHOR BAR (DENGAN GAMBAR DINAMIS)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[50],
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey[200]!),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: primaryPink, width: 2),
                            ),
                            child: CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.white,
                              // --- [UPDATE LOGIKA GAMBAR AUTHOR] ---
                              backgroundImage: authorImageUrl != null
                                  ? NetworkImage(_fixImageUrl(authorImageUrl))
                                  : const AssetImage('assets/navigasi/logo login.png') as ImageProvider,
                              onBackgroundImageError: (exception, stackTrace) {
                                debugPrint("Gagal load foto author");
                              },
                              // -------------------------------------
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(author, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: textDark)),
                                const SizedBox(height: 2),
                                Text(
                                    "Dipublikasikan ${_formatDate(rawDate?.toString())}",
                                    style: TextStyle(color: textGrey, fontSize: 12)
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),
                    Divider(color: Colors.grey[200], thickness: 1.5),
                    const SizedBox(height: 30),

                    // D. ISI ARTIKEL
                    if (_isLoading)
                      Center(child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: CircularProgressIndicator(color: primaryPink),
                      ))
                    else if (_errorMessage != null)
                      Center(child: Column(
                        children: [
                          Icon(Icons.error_outline, color: Colors.red[300], size: 40),
                          const SizedBox(height: 10),
                          Text(_errorMessage!, style: TextStyle(color: textGrey)),
                          TextButton(onPressed: _fetchArticleDetail, child: Text("Muat Ulang", style: TextStyle(color: darkPink)))
                        ],
                      ))
                    else
                      SelectableText(
                        content ?? "Konten belum tersedia.",
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.8,
                          color: Colors.grey[800],
                          fontWeight: FontWeight.w400,
                        ),
                        textAlign: TextAlign.justify,
                      ),

                    const SizedBox(height: 50),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}