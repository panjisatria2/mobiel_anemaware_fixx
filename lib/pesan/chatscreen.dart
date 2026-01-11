import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

// SESUAIKAN IMPORT INI DENGAN FOLDER KAMU
import '../service/socket_service.dart';
import '../service/api_config.dart';

class ChatScreen extends StatefulWidget {
  final int consultationId;
  final int currentUserId;
  final String token;

  const ChatScreen({
    super.key,
    required this.consultationId,
    required this.currentUserId,
    required this.token,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final Color _primaryPink = const Color(0xFFFF8FA3);
  final Color _darkPink = const Color(0xFFD63A63);
  final Color _bg = const Color(0xFFFDF5F7);
  final Color _myChatBubble = const Color(0xFFD63A63);
  final Color _opponentChatBubble = Colors.white;

  final SocketService _socketService = SocketService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> messages = [];
  bool isLoading = true;

  // Data Lawan Bicara
  String _opponentName = "Memuat...";
  String? _opponentImage;
  bool _isOnline = false; // Default Offline

  @override
  void initState() {
    super.initState();
    print("🚀 CHAT SCREEN READY. ID USER SAYA: ${widget.currentUserId}");

    _fetchChatHistory();
    _socketService.connect(widget.consultationId.toString());

    // --- LISTENER SOCKET ---
    _socketService.onNewMessage((data) {
      if (mounted) {
        var senderIdFromSocket = data['sender_id'] ?? data['senderId'] ?? data['user_id'];
        String incomingId = senderIdFromSocket.toString();
        String myId = widget.currentUserId.toString();

        if (incomingId == myId) return;

        setState(() {
          messages.add({
            'message': data['message'],
            'sender_id': senderIdFromSocket,
            'timestamp': data['timestamp'],
            'is_me': false,
          });
        });
        _scrollToBottom();
      }
    });
  }

  @override
  void dispose() {
    _socketService.disconnect(widget.consultationId.toString());
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // --- [FIX 1] LOGIKA URL GAMBAR CERDAS ---
  String? _fixImageUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    String cleanUrl = url.trim();

    // Fix Double URL
    if (cleanUrl.contains("/https://")) {
      final split = cleanUrl.split("/https://");
      if (split.length > 1) return "https://${split.last}";
    }

    // URL Valid
    if (cleanUrl.startsWith('http') && !cleanUrl.contains('127.0.0.1') && !cleanUrl.contains('localhost')) {
      return cleanUrl;
    }

    // URL Localhost -> Emulator/Ngrok
    if (cleanUrl.contains('127.0.0.1') || cleanUrl.contains('localhost')) {
      String baseDomain = ApiConfig.baseUrl.replaceAll('/api', '');
      return cleanUrl
          .replaceAll('http://127.0.0.1:5000', baseDomain)
          .replaceAll('http://localhost:5000', baseDomain)
          .replaceAll('localhost', '10.0.2.2')
          .replaceAll('127.0.0.1', '10.0.2.2');
    }

    // URL Relatif
    if (!cleanUrl.startsWith('http')) {
      String baseDomain = ApiConfig.baseUrl.replaceAll('/api', '');
      if (cleanUrl.startsWith('/')) cleanUrl = cleanUrl.substring(1);

      if (baseDomain.endsWith('/')) {
        return "$baseDomain$cleanUrl";
      } else {
        return "$baseDomain/$cleanUrl";
      }
    }
    return cleanUrl;
  }

  // --- [FIX 2] PARSE STATUS ONLINE (Lebih Kuat) ---
  bool _parseOnlineStatus(dynamic value) {
    // Cek Console: Apa isi raw datanya?
    print("🕵️ CEK STATUS ONLINE RAW: $value (Tipe: ${value.runtimeType})");

    if (value == null) return false;

    // Jika Boolean (true/false)
    if (value is bool) return value;

    // Jika Integer (1 = Online, 0 = Offline)
    if (value is int) return value == 1;

    // Jika String ("1", "true", "online")
    if (value is String) {
      String v = value.toLowerCase();
      return v == "1" || v == "true" || v == "online";
    }

    return false;
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut
        );
      }
    });
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return "";
    try {
      DateTime date = DateTime.parse(timestamp);
      if (!timestamp.endsWith('Z')) {
        date = DateTime.utc(date.year, date.month, date.day, date.hour, date.minute, date.second);
      }
      return DateFormat('HH:mm').format(date.toLocal());
    } catch (e) {
      return "";
    }
  }

  Future<void> _fetchChatHistory() async {
    try {
      final url = '${ApiConfig.baseUrl}/consultation/${widget.consultationId}/messages';
      final response = await http.get(Uri.parse(url), headers: {'Authorization': 'Bearer ${widget.token}'});

      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final data = body['data'];
        final opponent = data['info']['opponent'];

        // --- DEBUG DATA OPPONENT ---
        print("🔍 FULL INFO OPPONENT: $opponent");
        // ---------------------------

        if (mounted) {
          setState(() {
            _opponentName = opponent['full_name'] ?? opponent['name'] ?? 'Dokter';

            String? rawImg = opponent['image'] ?? opponent['profile_image'];
            _opponentImage = _fixImageUrl(rawImg);

            // GANTI LOGIKA LAMA DENGAN FUNGSI PARSE BARU
            // Coba cek key 'is_online', kalau tidak ada coba 'online'
            var rawOnline = opponent['is_online'] ?? opponent['online'];
            _isOnline = _parseOnlineStatus(rawOnline);

            messages = List<Map<String, dynamic>>.from(data['messages']);
            isLoading = false;
          });
        }
        _scrollToBottom();
      } else {
        if (mounted) setState(() => isLoading = false);
      }
    } catch (e) {
      print("Error fetch chat: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;
    String text = _controller.text.trim();
    _controller.clear();

    setState(() {
      messages.add({
        'message': text,
        'sender_id': widget.currentUserId,
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'is_me': true,
      });
    });
    _scrollToBottom();

    try {
      final url = '${ApiConfig.baseUrl}/consultation/send';
      await http.post(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer ${widget.token}', 'Content-Type': 'application/json'},
        body: json.encode({'consultation_id': widget.consultationId, 'message': text}),
      );
    } catch (e) { print("Gagal kirim pesan: $e"); }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: _bg,
        appBar: _buildHeader(),
        body: Column(
          children: [
            Expanded(
                child: isLoading
                    ? Center(child: CircularProgressIndicator(color: _darkPink))
                    : messages.isEmpty
                    ? _buildEmptyState()
                    : _buildChatList()
            ),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildHeader() {
    return AppBar(
      elevation: 0,
      backgroundColor: _darkPink,
      leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context)
      ),
      titleSpacing: 0,
      title: Row(children: [
        CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white,
            backgroundImage: (_opponentImage != null && _opponentImage!.isNotEmpty)
                ? NetworkImage(_opponentImage!)
                : null,
            child: (_opponentImage == null || _opponentImage!.isEmpty)
                ? Icon(Icons.person, color: _darkPink, size: 20)
                : null
        ),
        const SizedBox(width: 12),
        Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  _opponentName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)
              ),
              Row(
                  children: [
                    // Indikator Warna
                    Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(
                            color: _isOnline ? Colors.greenAccent : Colors.grey[400], // Hijau jika online, Abu jika offline
                            shape: BoxShape.circle
                        )
                    ),
                    const SizedBox(width: 6),
                    // Teks Status
                    Text(
                        _isOnline ? "Online" : "Offline",
                        style: TextStyle(
                            color: _isOnline ? Colors.greenAccent : Colors.white70,
                            fontSize: 12
                        )
                    )
                  ]
              )
            ]
        )
      ]),
    );
  }

  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];
        bool isMe;
        if (msg.containsKey('is_me')) { isMe = msg['is_me']; }
        else { isMe = msg['sender_id'].toString() == widget.currentUserId.toString(); }

        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: isMe ? _myChatBubble : _opponentChatBubble,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
                bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
                bottomRight: isMe ? Radius.zero : const Radius.circular(16),
              ),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(msg['message'] ?? "", style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 15, height: 1.3)),
              const SizedBox(height: 4),
              Text(_formatTime(msg['timestamp']), style: TextStyle(fontSize: 10, color: isMe ? Colors.white70 : Colors.grey)),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.mark_chat_unread_outlined, size: 60, color: Colors.grey.shade300), const SizedBox(height: 10), Text("Mulai percakapan...", style: TextStyle(color: Colors.grey.shade500))]));
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -1))]),
      child: SafeArea(child: Row(children: [
        Expanded(child: Container(decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(24)), child: TextField(controller: _controller, minLines: 1, maxLines: 3, onTap: _scrollToBottom, decoration: const InputDecoration(hintText: "Tulis pesan...", hintStyle: TextStyle(color: Colors.grey, fontSize: 14), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10))))),
        const SizedBox(width: 12),
        InkWell(onTap: _sendMessage, child: CircleAvatar(radius: 22, backgroundColor: _darkPink, child: const Icon(Icons.send_rounded, color: Colors.white, size: 20)))
      ])),
    );
  }
}