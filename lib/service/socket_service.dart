import 'package:anemaware/service/api_config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
// Import config

class SocketService {
  late IO.Socket socket;

  void connect(String consultationId) {
    // Ambil Base URL dan hilangkan '/api' di belakangnya untuk koneksi socket
    // Misal: https://domain.com/api -> https://domain.com/
    String socketUrl = ApiConfig.baseUrl.replaceAll('/api', '');

    socket = IO.io(socketUrl, IO.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect()
        .build());

    socket.connect();

    socket.onConnect((_) {
      print('⚡ Connected to Socket Server');
      String roomName = "consultation_$consultationId";
      socket.emit('join', {'room': roomName});
      print("➡️ Bergabung ke room: $roomName");
    });

    socket.onDisconnect((_) => print('❌ Disconnected'));
    socket.onConnectError((err) => print('⚠️ Socket Error: $err'));
  }

  void onNewMessage(Function(dynamic) callback) {
    socket.on('new_message', (data) {
      callback(data);
    });
  }

  void disconnect(String consultationId) {
    if (socket.connected) {
      String roomName = "consultation_$consultationId";
      socket.emit('leave', {'room': roomName});
      socket.disconnect();
    }
  }
}