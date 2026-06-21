import 'package:web_socket_channel/web_socket_channel.dart';

class EspService {
  static final EspService instance = EspService._();
  EspService._();

  void connect() {}
  void disconnect() {}

  // Kirim ke IP spesifik per siswa
  Future<void> sendToIp(String command, String ip) async {
    if (ip.isEmpty) return;
    try {
      final ch = WebSocketChannel.connect(Uri.parse('ws://$ip/ws'));
      ch.sink.add(command);
      await Future.delayed(const Duration(milliseconds: 300));
      ch.sink.close();
    } catch (_) {}
  }
}