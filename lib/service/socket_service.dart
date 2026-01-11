import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:anemaware/service/api_config.dart'; // Sesuaikan path jika merah

class SocketService {
  IO.Socket? socket;

  void connect(String consultationId) {
    // 1. Bersihkan URL (Hapus /api dan trailing slash)
    String socketUrl = ApiConfig.baseUrl;

    // Jika URL berakhiran /api (standar Laravel/Flask), hapus karena Socket.io butuh root URL
    if (socketUrl.endsWith('/api')) {
      socketUrl = socketUrl.replaceAll('/api', '');
    }
    if (socketUrl.endsWith('/')) {
      socketUrl = socketUrl.substring(0, socketUrl.length - 1);
    }

    print("🔌 Mencoba connect ke Socket URL: $socketUrl");

    // 2. Konfigurasi & Koneksi
    socket = IO.io(socketUrl, IO.OptionBuilder()
        .setTransports(['websocket']) // Wajib Websocket
        .disableAutoConnect()
        .enableForceNew()             // PENTING: Paksa sesi baru (anti-cache)
        .build());

    socket!.connect();

    // 3. Event Listeners
    socket!.onConnect((_) {
      print('⚡ Connected to Socket Server');
      String roomName = "consultation_$consultationId";
      socket!.emit('join', {'room': roomName});
      print("➡️ Bergabung ke room: $roomName");
    });

    socket!.onDisconnect((_) => print('❌ Disconnected'));
    socket!.onConnectError((err) => print('⚠️ Socket Error: $err'));
  }

  void onNewMessage(Function(dynamic) callback) {
    // PENTING: Hapus listener lama dulu sebelum buat baru
    // Ini mencegah fungsi dipanggil 2x jika widget ter-rebuild
    socket?.off('new_message');

    socket?.on('new_message', (data) {
      print("📩 Socket Data Masuk: $data");
      callback(data);
    });
  }

  void disconnect(String consultationId) {
    if (socket != null && socket!.connected) {
      String roomName = "consultation_$consultationId";
      socket!.emit('leave', {'room': roomName});
      socket!.disconnect();
      socket!.dispose(); // Bersihkan memori socket sepenuhnya
      print("❌ Socket Disconnected & Disposed");
    }
  }
}