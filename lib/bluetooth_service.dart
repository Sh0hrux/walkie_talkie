import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:permission_handler/permission_handler.dart';

enum DeviceRole { none, host, client }
enum BleConnectionState { disconnected, scanning, advertising, connecting, connected }
enum TalkState { idle, talking, receiving }

const int kBtPort        = 9999;
const int kBtPacketAudio = 0x01;

const int _kSampleRate = 16000;
const int _kChannels   = 1;
const int _kChunkMs    = 20;

class WalkieTalkieService extends ChangeNotifier {
  DeviceRole role = DeviceRole.none;
  BleConnectionState connectionState = BleConnectionState.disconnected;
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
        sampleRate: _kSampleRate,
        channelCount: _kChannels,
      );
      await FlutterPcmSound.setFeedThreshold(
          (_kSampleRate * _kChunkMs / 1000).round());
      FlutterPcmSound.setFeedCallback(_onPcmFeedNeeded);
      _pcmReady = true;
    } catch (e) {
      debugPrint('PCM setup xatosi: $e');
    }
  }

  void _onPcmFeedNeeded(int remainingFrames) {
    if (_pcmBuffer.isEmpty) return;
    final samples = List<int>.from(_pcmBuffer);
    _pcmBuffer.clear();
    FlutterPcmSound.feed(PcmArrayInt16.fromList(samples));
  }

  // ── HOST ──────────────────────────────────────────────────────────────────
  Future<void> startAsHost() async {
    if (!await requestPermissions()) {
      statusMessage = 'Mikrofon ruxsati berilmadi';
      notifyListeners();
      return;
    }
    await _setupPcmPlayer();
    role = DeviceRole.host;
    connectionState = BleConnectionState.advertising;
    hostIpAddress = await _getLocalIp();
    statusMessage = 'Client kutilmoqda...\nSizning IP: ${hostIpAddress ?? "?"}\nPort: $kBtPort';
    notifyListeners();

    try {
      _serverSocket = await ServerSocket.bind(
          InternetAddress.anyIPv4, kBtPort, shared: true);
      _serverSocket!.listen((socket) {
        if (_remoteSocket != null) { socket.destroy(); return; }
        _remoteSocket = socket;
        _setupSocket(socket);
        connectionState = BleConnectionState.connected;
        connectedDeviceName = socket.remoteAddress.address;
        statusMessage = '✅ Ulandi: ${socket.remoteAddress.address}';
        notifyListeners();
      });
    } catch (e) {
      connectionState = BleConnectionState.disconnected;
      statusMessage = 'Server xatosi: $e';
      notifyListeners();
    }
  }

  // ── CLIENT ────────────────────────────────────────────────────────────────
  Future<void> startAsClient({String hostIp = ''}) async {
    if (hostIp.isEmpty) {
      statusMessage = 'Host IP manzilini kiriting';
      notifyListeners();
      return;
    }
    if (!await requestPermissions()) {
      statusMessage = 'Mikrofon ruxsati berilmadi';
      notifyListeners();
      return;
    }
    await _setupPcmPlayer();
    role = DeviceRole.client;
    connectionState = BleConnectionState.connecting;
    statusMessage = 'Ulanilmoqda: $hostIp...';
    notifyListeners();

    try {
      _remoteSocket = await Socket.connect(hostIp, kBtPort,
          timeout: const Duration(seconds: 10));
      _setupSocket(_remoteSocket!);
      connectionState = BleConnectionState.connected;
      connectedDeviceName = hostIp;
      statusMessage = '✅ Ulandi: $hostIp';
      notifyListeners();
    } on SocketException catch (e) {
      connectionState = BleConnectionState.disconnected;
      statusMessage = '❌ ${e.message}';
      notifyListeners();
    } on TimeoutException {
      connectionState = BleConnectionState.disconnected;
      statusMessage = '❌ Vaqt tugadi';
      notifyListeners();
    } catch (e) {
      connectionState = BleConnectionState.disconnected;
      statusMessage = '❌ $e';
      notifyListeners();
    }
  }

  // ── SOCKET ────────────────────────────────────────────────────────────────
  void _setupSocket(Socket s) {
    s.listen(_onRawData,
        onError: (_) => _onDeviceDisconnected(),
        onDone: _onDeviceDisconnected,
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

      if (type == kBtPacketAudio) {
        _onAudioReceived(payload);
      }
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
      debugPrint('Send xatosi: $e');
    }
  }

  // ── AUDIO YUBORISH — real-time stream ─────────────────────────────────────
  Future<void> startTalking() async {
    if (connectionState != BleConnectionState.connected || isMuted) return;

    talkState = TalkState.talking;
    notifyListeners();

    if (!await _recorder.hasPermission()) {
      talkState = TalkState.idle;
      notifyListeners();
      return;
    }

    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: _kSampleRate,
          numChannels: _kChannels,
        ),
      );

      _audioStreamSub = stream.listen((chunk) {
        if (chunk.isEmpty) return;
        _sendPacket(kBtPacketAudio, chunk);
      });
    } catch (e) {
      debugPrint('Stream xatosi: $e');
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

  // ── AUDIO QABUL — real-time PCM feed ──────────────────────────────────────
  void _onAudioReceived(Uint8List pcmBytes) {
    if (talkState != TalkState.receiving) {
      talkState = TalkState.receiving;
      notifyListeners();
      FlutterPcmSound.start();
    }

    for (int i = 0; i + 1 < pcmBytes.length; i += 2) {
      final sample = pcmBytes[i] | (pcmBytes[i + 1] << 8);
      _pcmBuffer.add(sample < 32768 ? sample : sample - 65536);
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

  // ── BOSHQARUV ─────────────────────────────────────────────────────────────
  void toggleMute() {
    isMuted = !isMuted;
    if (isMuted && talkState == TalkState.talking) stopTalking();
    notifyListeners();
  }

  void _onDeviceDisconnected() {
    connectionState = BleConnectionState.disconnected;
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
    role = DeviceRole.none;
    connectionState = BleConnectionState.disconnected;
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
