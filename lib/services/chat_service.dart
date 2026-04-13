import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';

enum ChatRole { none, host, client }
enum ChatConnectionState { disconnected, waiting, connecting, connected }

const int kChatPort = 7777;

class ChatService extends ChangeNotifier {
  ChatRole role = ChatRole.none;
  ChatConnectionState connectionState = ChatConnectionState.disconnected;
  String statusMessage = 'Ulanmagan';
  String? connectedDeviceName;
  String? hostIpAddress;

  final List<Map<String, dynamic>> messages = [];

  ServerSocket? _serverSocket;
  Socket? _remoteSocket;
  final List<int> _rxBuf = [];

  Future<String?> getLocalIp() async {
    try {
      final ifaces = await NetworkInterface.list(
          type: InternetAddressType.IPv4, includeLinkLocal: false);
      for (var i in ifaces) {
        for (var a in i.addresses) {
          if (!a.isLoopback &&
              (a.address.startsWith('192.168.') ||
               a.address.startsWith('10.') ||
               a.address.startsWith('172.'))) {
            return a.address;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  // ── HOST ──────────────────────────────────────────────────────────────────
  Future<void> startAsHost() async {
    role = ChatRole.host;
    connectionState = ChatConnectionState.waiting;
    hostIpAddress = await getLocalIp();
    statusMessage = 'Client kutilmoqda...\nPort: $kChatPort';
    notifyListeners();

    try {
      _serverSocket = await ServerSocket.bind(
          InternetAddress.anyIPv4, kChatPort, shared: true);
      _serverSocket!.listen((socket) {
        if (_remoteSocket != null) { socket.destroy(); return; }
        _remoteSocket = socket;
        _setupSocket(socket);
        connectionState = ChatConnectionState.connected;
        connectedDeviceName = socket.remoteAddress.address;
        statusMessage = '✅ Ulandi: ${socket.remoteAddress.address}';
        notifyListeners();
      });
    } catch (e) {
      connectionState = ChatConnectionState.disconnected;
      statusMessage = 'Server xatosi: $e';
      notifyListeners();
    }
  }

  // ── CLIENT ────────────────────────────────────────────────────────────────
  Future<void> startAsClient(String hostIp) async {
    role = ChatRole.client;
    connectionState = ChatConnectionState.connecting;
    statusMessage = 'Ulanilmoqda...';
    notifyListeners();

    try {
      _remoteSocket = await Socket.connect(hostIp, kChatPort,
          timeout: const Duration(seconds: 10));
      _setupSocket(_remoteSocket!);
      connectionState = ChatConnectionState.connected;
      connectedDeviceName = hostIp;
      statusMessage = '✅ Ulandi: $hostIp';
      notifyListeners();
    } on SocketException catch (e) {
      connectionState = ChatConnectionState.disconnected;
      statusMessage = '❌ ${e.message}';
      notifyListeners();
    } on TimeoutException {
      connectionState = ChatConnectionState.disconnected;
      statusMessage = '❌ Vaqt tugadi';
      notifyListeners();
    } catch (e) {
      connectionState = ChatConnectionState.disconnected;
      statusMessage = '❌ $e';
      notifyListeners();
    }
  }

  void _setupSocket(Socket s) {
    s.listen(_onRawData,
        onError: (_) => _onDisconnected(),
        onDone: _onDisconnected,
        cancelOnError: true);
  }

  // Protokol: [len:4 big-endian][utf8 payload]
  void _onRawData(List<int> data) {
    _rxBuf.addAll(data);
    while (_rxBuf.length >= 4) {
      final len = (_rxBuf[0] << 24) | (_rxBuf[1] << 16) |
                  (_rxBuf[2] << 8)  |  _rxBuf[3];
      if (len <= 0 || len > 64 * 1024) { _rxBuf.clear(); return; }
      if (_rxBuf.length < 4 + len) break;
      final payload = Uint8List.fromList(_rxBuf.sublist(4, 4 + len));
      _rxBuf.removeRange(0, 4 + len);
      final text = utf8.decode(payload);
      messages.add({'text': text, 'time': DateTime.now(), 'isMe': false});
      notifyListeners();
    }
  }

  void sendMessage(String text) {
    if (_remoteSocket == null || text.trim().isEmpty) return;
    final payload = utf8.encode(text.trim());
    final len = payload.length;
    try {
      _remoteSocket!.add([
        (len >> 24) & 0xFF, (len >> 16) & 0xFF,
        (len >> 8)  & 0xFF,  len        & 0xFF,
      ]);
      _remoteSocket!.add(payload);
    } catch (e) {
      debugPrint('Chat send xatosi: $e');
    }
    messages.add({'text': text.trim(), 'time': DateTime.now(), 'isMe': true});
    notifyListeners();
  }

  void _onDisconnected() {
    connectionState = ChatConnectionState.disconnected;
    connectedDeviceName = null;
    statusMessage = '❌ Ulanish uzildi';
    _remoteSocket = null;
    notifyListeners();
  }

  Future<void> disconnect() async {
    await _remoteSocket?.close();
    await _serverSocket?.close();
    _remoteSocket = null;
    _serverSocket = null;
    _rxBuf.clear();
    role = ChatRole.none;
    connectionState = ChatConnectionState.disconnected;
    statusMessage = 'Ulanmagan';
    connectedDeviceName = null;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
