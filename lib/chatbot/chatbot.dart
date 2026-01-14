import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:anemaware/login/login.dart';

import '../service/api_config.dart';

class Chatbot extends StatefulWidget {
  const Chatbot({super.key});

  @override
  State<Chatbot> createState() => _ChatbotState();
}

class _ChatbotState extends State<Chatbot> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final Color primaryColor = const Color(0xFFD67B89);
  final Color secondaryColor = const Color(0xFFFFF4F6);
  final Color botBubbleColor = const Color(0xFFF2F4F8);

  List<Map<String, dynamic>> _messages = [];
  List<dynamic> _sessions = [];
  int? _currentSessionId;
  String? _token;

  bool _isLoadingHistory = false;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _initializeUser();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ================= LOGIC =================

  Future<void> _initializeUser() async {
    final token = await _secureStorage.read(key: 'auth_token');

    if (token == null) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const Login()),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _token = token;
      });
      _fetchSessions();
    }
  }

  Map<String, String> get _authHeaders {
    return {
      "Content-Type": "application/json",
      "Authorization": "Bearer $_token",
    };
  }

  Future<void> _fetchSessions() async {
    if (_token == null) return;
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/chatbot/sessions'),
        headers: _authHeaders,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _sessions = data['sessions'] ?? [];
          });
        }
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      }
    } catch (e) {
      debugPrint("Error fetching sessions: $e");
    }
  }

  Future<void> _loadSessionHistory(int sessionId) async {
    if (_token == null) return;

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }

    setState(() {
      _isLoadingHistory = true;
      _currentSessionId = sessionId;
      _messages = [];
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/chatbot/history/$sessionId'),
        headers: _authHeaders,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> history = data['messages'];

        if (mounted) {
          setState(() {
            _messages = history.map((m) {
              String content = m['content'] ?? "";
              content = content.replaceAll(RegExp(r'\(Jawaban: \d+\)'), '');
              return {"role": m['role'], "content": content.trim()};
            }).toList();
          });
          _scrollToBottom();
        }
      } else if (response.statusCode == 401) {
        _handleTokenExpired();
      }
    } catch (e) {
      debugPrint("Error loading history: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingHistory = false;
        });
      }
    }
  }

  Future<void> _handleSendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _token == null) return;

    setState(() {
      _messages.add({"role": "user", "content": text});
      _isSending = true;
    });

    _controller.clear();
    _scrollToBottom();

    try {
      int? sessionIdToUse = _currentSessionId;

      // A. Buat sesi baru jika belum ada
      if (sessionIdToUse == null) {
        final sessionResponse = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/chatbot/session'),
          headers: _authHeaders,
          body: jsonEncode({
            "title": text.length > 25 ? "${text.substring(0, 25)}..." : text,
          }),
        );

        if (sessionResponse.statusCode == 201) {
          final sessionData = jsonDecode(sessionResponse.body);
          sessionIdToUse = sessionData['session_id'];

          if (mounted) {
            setState(() {
              _currentSessionId = sessionIdToUse;
            });
            _fetchSessions();
          }
        } else if (sessionResponse.statusCode == 401) {
          _handleTokenExpired();
          return;
        }
      }

      // B. Kirim pesan
      if (sessionIdToUse != null) {
        final sendResponse = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/chatbot/send'),
          headers: _authHeaders,
          body: jsonEncode({
            "session_id": sessionIdToUse,
            "message": text,
          }),
        );

        if (sendResponse.statusCode == 200) {
          final replyData = jsonDecode(sendResponse.body);
          String botReply = (replyData['reply'] ?? "").toString();
          botReply = botReply.replaceAll(RegExp(r'\(Jawaban: \d+\)'), '').trim();

          // DEBUG (opsional) – hapus kalau sudah aman
          debugPrint("BOT LEN: ${botReply.length}");
          if (botReply.isNotEmpty) {
            final tailLen = botReply.length > 80 ? 80 : botReply.length;
            debugPrint("BOT TAIL: ${botReply.substring(botReply.length - tailLen)}");
          }

          if (mounted) {
            setState(() {
              _messages.add({"role": "assistant", "content": botReply});
            });
          }
        } else if (sendResponse.statusCode == 401) {
          _handleTokenExpired();
        } else {
          throw Exception("Gagal kirim pesan: ${sendResponse.statusCode}");
        }
      }
    } catch (e) {
      debugPrint("Error sending: $e");
      if (mounted) {
        setState(() {
          _messages.add({
            "role": "error",
            "content": "Gagal terhubung ke server."
          });
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _handleTokenExpired() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Sesi habis, silakan login kembali."),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const Login()),
      );
    }
  }

  void _createNewChat() {
    setState(() {
      _currentSessionId = null;
      _messages = [];
    });
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  double _bubbleMaxWidth(BuildContext context) {
    return MediaQuery.of(context).size.width * 0.78; // 78% lebar layar
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: secondaryColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.menu_rounded, color: primaryColor),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text(
          'ANEMAWARE BOT',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: primaryColor),
            onPressed: _createNewChat,
            tooltip: "Chat Baru",
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: Colors.white,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 60,
                bottom: 20,
                left: 24,
                right: 24,
              ),
              color: primaryColor,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Riwayat Chat",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    "Arsip konsultasi",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: Icon(Icons.add, color: primaryColor),
              title: Text(
                "Mulai Chat Baru",
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onTap: _createNewChat,
            ),
            const Divider(height: 1),
            Expanded(
              child: _sessions.isEmpty
                  ? Center(
                child: Text(
                  "Belum ada riwayat",
                  style: TextStyle(color: Colors.grey[400]),
                ),
              )
                  : ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: _sessions.length,
                itemBuilder: (context, index) {
                  final session = _sessions[index];
                  final isSelected =
                      session['session_id'] == _currentSessionId;
                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: primaryColor.withOpacity(0.1),
                    leading: Icon(
                      Icons.history,
                      color: isSelected ? primaryColor : Colors.grey,
                    ),
                    title: Text(
                      session['title'] ?? "Percakapan",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color:
                        isSelected ? primaryColor : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    onTap: () => _loadSessionHistory(session['session_id']),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                color: Colors.white,
                child: _isLoadingHistory
                    ? Center(
                  child:
                  CircularProgressIndicator(color: primaryColor),
                )
                    : _messages.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                  controller: _scrollController,
                  // PENTING: padding bawah dibuat besar supaya akhir pesan tidak ketutup input
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
                  itemCount: _messages.length + (_isSending ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _messages.length && _isSending) {
                      return _buildTypingIndicator();
                    }
                    if (index >= _messages.length) {
                      return const SizedBox.shrink();
                    }

                    final msg = _messages[index];
                    final role = msg['role'];

                    if (role == 'user') {
                      return _buildUserBubble(msg['content']);
                    } else if (role == 'assistant') {
                      return _buildBotBubble(msg['content']);
                    } else {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            msg['content'],
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: secondaryColor,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        controller: _controller,
                        enabled: !_isSending,
                        style: const TextStyle(fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'Ketik pesan...',
                          hintStyle: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _handleSendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: _isSending ? null : _handleSendMessage,
                    borderRadius: BorderRadius.circular(50),
                    child: CircleAvatar(
                      backgroundColor:
                      _isSending ? Colors.grey[300] : primaryColor,
                      radius: 24,
                      child: _isSending
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- WIDGET PENDUKUNG ---
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.health_and_safety_outlined,
              size: 50, color: primaryColor.withOpacity(0.6)),
          const SizedBox(height: 16),
          Text(
            "Halo! Ada yang bisa saya bantu?",
            style: TextStyle(
              color: Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Tanyakan seputar gejala atau info anemia.",
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildUserBubble(String message) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _bubbleMaxWidth(context),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16, left: 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: primaryColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
            ),
          ),
          child: Text(
            message,
            softWrap: true,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ),
      ),
    );
  }

  Widget _buildBotBubble(String message) {
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _bubbleMaxWidth(context),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 16, right: 20),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: botBubbleColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
          ),
          child: SelectableText(
            message,
            // Jangan pakai maxLines agar tidak kepotong
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: botBubbleColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        child: SizedBox(
          width: 40,
          height: 10,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _dot(primaryColor.withOpacity(0.4)),
              _dot(primaryColor.withOpacity(0.6)),
              _dot(primaryColor.withOpacity(1.0)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}