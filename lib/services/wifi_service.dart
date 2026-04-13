import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:permission_handler/permission_handler.dart';

enum WifiRole { none, host, client }
enum WifiConnectionState { disconnected, waiting, connecting, connected }
enum TalkState { idle, talking, receiving }

const int kWifiPort    = 8888;
const int kPacketAudio = 0x01;
const int _kSampleRate = 16000;
const int _kChannels   = 1;
const int _kChunkMs    = 20;

class WifiWalkieService extends ChangeNotifier {
  WifiRole role = WifiRole.none;
  WifiConnectionState connectionState = WifiConnectionState.disconnected;
  TalkState talkState = TalkState.idle;
  String statusMessage = 'Ulanmagan';
  String? connectedDeviceName;
  bool isMuted = false;
  String? hostIpAddress;

  ServerSocket? _serverSocket;
  Socket? _remoteSocket;

  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _audioStreamSub;

  bool _pcmReady = false;
  final List<int> _pcmBuffer = [];

  Future<bool> requestPermissions() async {
    final s = await [Permission.microphone].request();
    return s.values.every((v) => v.isGranted);
  }

  Future<String?> _getLocalIp() async {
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

  Future<void> _setupPcmPlayer() async {
    if (_pcmReady) return;
    try {
      await FlutterPcmSound.setup(
          sampleRate: _kSampleRate, channelCount: _kChannels);
      await FlutterPcmSound.setFeedThreshold(
          (_kSampleRate * _kChunkMs / 1000).round());
      FlutterPcmSound.setFeedCallback(_onPcmFeedNeeded);
      _pcmReady = true;
    } catch (e) {
      debugPrint('PCM setup: $e');
    }
  }

  void _onPcmFeedNeeded(int remaining) {
    if (_pcmBuffer.isEmpty) return;
    final s = List<int>.from(_pcmBuffer);
    _pcmBuffer.clear();
    FlutterPcmSound.feed(PcmArrayInt16.fromList(s));
  }

  // ── HOST ──────────────────────────────────────────────────────────────────
  Future<void> startAsHost() async {
    if (!await requestPermissions()) {
      statusMessage = 'Mikrofon ruxsati berilmadi';
      notifyListeners();
      return;
    }
    await _setupPcmPlayer();
    role = WifiRole.host;
    connectionState = WifiConnectionState.waiting;
    hostIpAddress = await _getLocalIp();
    statusMessage = 'Client kutilmoqda...\nPort: $kWifiPort';
    notifyListeners();

    try {
      _serverSocket = await ServerSocket.bind(
          InternetAddress.anyIPv4, kWifiPort, shared: true);
      _serverSocket!.listen((socket) {
        if (_remoteSocket != null) { socket.destroy(); return; }
        _remoteSocket = socket;
        _setupSocket(socket);
        connectionState = WifiConnectionState.connected;
        connectedDeviceName = socket.remoteAddress.address;
        statusMessage = '✅ Ulandi: ${socket.remoteAddress.address}';
        notifyListeners();
      });
    } catch (e) {
      connectionState = WifiConnectionState.disconnected;
      statusMessage = 'Server xatosi: $e';
      notifyListeners();
    }
  }

  // ── CLIENT ────────────────────────────────────────────────────────────────
  Future<void> startAsClient(String hostIp) async {
    if (!await requestPermissions()) {
      statusMessage = 'Mikrofon ruxsati berilmadi';
      notifyListeners();
      return;
    }
    await _setupPcmPlayer();
    role = WifiRole.client;
    connectionState = WifiConnectionState.connecting;
    statusMessage = 'Ulanilmoqda...';
    notifyListeners();

    try {
      _remoteSocket = await Socket.connect(hostIp, kWifiPort,
          timeout: const Duration(seconds: 10));
      _setupSocket(_remoteSocket!);
      connectionState = WifiConnectionState.connected;
      connectedDeviceName = hostIp;
      statusMessage = '✅ Ulandi: $hostIp';
      notifyListeners();
    } on SocketException catch (e) {
      connectionState = WifiConnectionState.disconnected;
      statusMessage = '❌ ${e.message}';
      notifyListeners();
    } on TimeoutException {
      connectionState = WifiConnectionState.disconnected;
      statusMessage = '❌ Vaqt tugadi';
      notifyListeners();
    } catch (e) {
      connectionState = WifiConnectionState.disconnected;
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

  final List<int> _rxBuf = [];

  void _onRawData(List<int> data) {
    _rxBuf.addAll(data);
    _parsePackets();
  }

  void _parsePackets() {
    while (_rxBuf.length >= 5) {
      final type = _rxBuf[0];
      final len = (_rxBuf[1] << 24) | (_rxBuf[2] << 16) |
                  (_rxBuf[3] << 8)  |  _rxBuf[4];
      if (len <= 0 || len > 512 * 1024) { _rxBuf.clear(); return; }
      if (_rxBuf.length < 5 + len) break;
      final payload = Uint8List.fromList(_rxBuf.sublist(5, 5 + len));
      _rxBuf.removeRange(0, 5 + len);
      if (type == kPacketAudio) _onAudioReceived(payload);
    }
  }

  void _sendPacket(int type, List<int> payload) {
    final s = _remoteSocket;
    if (s == null) return;
    final len = payload.length;
    try {
      s.add([
        type,
        (len >> 24) & 0xFF, (len >> 16) & 0xFF,
        (len >> 8)  & 0xFF,  len        & 0xFF,
      ]);
      s.add(payload);
    } catch (e) {
      debugPrint('Send: $e');
    }
  }

  // ── AUDIO YUBORISH — real-time stream ─────────────────────────────────────
  Future<void> startTalking() async {
    if (connectionState != WifiConnectionState.connected || isMuted) return;
    talkState = TalkState.talking;
    notifyListeners();

    if (!await _recorder.hasPermission()) {
      talkState = TalkState.idle;
      notifyListeners();
      return;
    }

    try {
      final stream = await _recorder.startStream(const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: _kSampleRate,
        numChannels: _kChannels,
      ));
      _audioStreamSub = stream.listen((chunk) {
        if (chunk.isNotEmpty) _sendPacket(kPacketAudio, chunk);
      });
    } catch (e) {
      debugPrint('Stream: $e');
      talkState = TalkState.idle;
      notifyListeners();
    }
  }

  Future<void> stopTalking() async {
    await _audioStreamSub?.cancel();
    _audioStreamSub = null;
    if (await _recorder.isRecording()) await _recorder.stop();
    talkState = TalkState.idle;
    notifyListeners();
  }

  // ── AUDIO QABUL ───────────────────────────────────────────────────────────
  void _onAudioReceived(Uint8List pcmBytes) {
    if (talkState != TalkState.receiving) {
      talkState = TalkState.receiving;
      notifyListeners();
      FlutterPcmSound.start();
    }
    for (int i = 0; i + 1 < pcmBytes.length; i += 2) {
      final s = pcmBytes[i] | (pcmBytes[i + 1] << 8);
      _pcmBuffer.add(s < 32768 ? s : s - 65536);
    }
    _onPcmFeedNeeded(0);
    _scheduleIdleReset();
  }

  Timer? _idleTimer;
  void _scheduleIdleReset() {
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(milliseconds: 500), () {
      if (talkState == TalkState.receiving) {
        talkState = TalkState.idle;
        notifyListeners();
      }
    });
  }

  void toggleMute() {
    isMuted = !isMuted;
    if (isMuted && talkState == TalkState.talking) stopTalking();
    notifyListeners();
  }

  void _onDisconnected() {
    connectionState = WifiConnectionState.disconnected;
    connectedDeviceName = null;
    talkState = TalkState.idle;
    statusMessage = '❌ Ulanish uzildi';
    _remoteSocket = null;
    notifyListeners();
  }

  Future<void> disconnect() async {
    _idleTimer?.cancel();
    await _audioStreamSub?.cancel();
    _audioStreamSub = null;
    if (await _recorder.isRecording()) await _recorder.stop();
    await _remoteSocket?.close();
    await _serverSocket?.close();
    _remoteSocket = null;
    _serverSocket = null;
    _rxBuf.clear();
    _pcmBuffer.clear();
    if (_pcmReady) {
      try { await FlutterPcmSound.release(); } catch (_) {}
      _pcmReady = false;
    }
    role = WifiRole.none;
    connectionState = WifiConnectionState.disconnected;
    talkState = TalkState.idle;
    statusMessage = 'Ulanmagan';
    connectedDeviceName = null;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    _recorder.dispose();
    super.dispose();
  }
}
