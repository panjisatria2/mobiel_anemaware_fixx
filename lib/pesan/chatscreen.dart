import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../service/socket_service.dart';
import '../service/api_config.dart';

class ChatScreen extends StatefulWidget {
  final int consultationId;
  final int currentUserId;
  final String token;

  const ChatScreen({
    Key? key,
    required this.consultationId,
    required this.currentUserId,
    required this.token,
  }) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // TEMA PINK
  final Color _primaryPink = const Color(0xFFFF8FA3);
  final Color _darkPink = const Color(0xFFD63A63);
  final Color _bg = const Color(0xFFFDF5F7);

  final SocketService _socketService = SocketService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> messages = [];
  bool isLoading = true;

  String _opponentName = "Memuat...";
  String? _opponentImage;

  @override
  void initState() {
    super.initState();
    fetchChatHistory();

    _socketService.connect(widget.consultationId.toString());

    _socketService.onNewMessage((data) {
      if (mounted) {
        String incomingSender = (data['sender_id'] ?? data['senderId']).toString();
        if (incomingSender == widget.currentUserId.toString()) return;

        setState(() {
          data['is_me'] = false;
          messages.add(data);
        });

        scrollToBottom();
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

  String? _fixImageUrl(String? originalUrl) {
    if (originalUrl == null) return null;
    if (originalUrl.contains('127.0.0.1')) {
      String root = ApiConfig.baseUrl.replaceAll('/api', '');
      return originalUrl.replaceAll("http://127.0.0.1:5000", root);
    }
    return originalUrl;
  }

  // =================================================================
  // FETCH HISTORY
  // =================================================================
  Future<void> fetchChatHistory() async {
    try {
      final url =
          '${ApiConfig.baseUrl}/consultation/${widget.consultationId}/messages';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );

      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final data = body['data'];

        final opponent = data['info']['opponent'];

        if (mounted) {
          setState(() {
            _opponentName = opponent['name'] ?? 'Dokter';
            _opponentImage = _fixImageUrl(opponent['image']);
            messages = List<Map<String, dynamic>>.from(data['messages']);
            isLoading = false;
          });
        }

        scrollToBottom();
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // =================================================================
  // SEND MESSAGE
  // =================================================================
  Future<void> sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    String text = _controller.text.trim();
    _controller.clear();

    // tambah langsung
    setState(() {
      messages.add({
        'message': text,
        'sender_id': widget.currentUserId,
        'timestamp': DateTime.now().toIso8601String(),
        'is_me': true,
      });
    });

    scrollToBottom();

    try {
      final url = '${ApiConfig.baseUrl}/consultation/send';

      await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer ${widget.token}',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'consultation_id': widget.consultationId,
          'message': text,
        }),
      );
    } catch (_) {}
  }

  void scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 80), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // =================================================================
  // UI CHAT SCREEN
  // =================================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildPinkHeader(),
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? Center(child: CircularProgressIndicator(color: _darkPink))
                : messages.isEmpty
                ? Center(
                child: Text("Mulai percakapan...",
                    style: TextStyle(color: Colors.grey)))
                : _buildChatList(),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  // =================================================================
  // HEADER
  // =================================================================
  PreferredSizeWidget _buildPinkHeader() {
    return AppBar(
      elevation: 0,
      backgroundColor: _darkPink,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [_darkPink, _primaryPink],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white,
            backgroundImage:
            _opponentImage != null ? NetworkImage(_opponentImage!) : null,
            child: _opponentImage == null
                ? Icon(Icons.person, color: _darkPink)
                : null,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _opponentName,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16),
              ),
              const Text("Online",
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  // =================================================================
  // LIST CHAT
  // =================================================================
  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];

        bool isMe;
        if (msg.containsKey('is_me')) {
          isMe = msg['is_me'];
        } else {
          isMe =
              msg['sender_id'].toString() == widget.currentUserId.toString();
        }

        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75),
            decoration: BoxDecoration(
              color: isMe ? _darkPink : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft:
                isMe ? const Radius.circular(16) : Radius.zero,
                bottomRight:
                isMe ? Radius.zero : const Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  msg['message'] ?? "",
                  style: TextStyle(
                    color: isMe ? Colors.white : Colors.black87,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  msg['timestamp'] != null
                      ? DateFormat('HH:mm').format(
                      DateTime.parse(msg['timestamp']).toLocal())
                      : "",
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe ? Colors.white70 : Colors.grey,
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  // =================================================================
  // INPUT AREA
  // =================================================================
  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(color: Colors.white),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  hintText: "Tulis pesan...",
                  border: InputBorder.none,
                  contentPadding:
                  EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onSubmitted: (_) => sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 22,
            backgroundColor: _darkPink,
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: sendMessage,
            ),
          )
        ],
      ),
    );
  }
}
