import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/wifi_service.dart';
import 'wifi_walkie_screen.dart';

// ───────────────────────────────────────────────────────────────────────────
// WiFi ROLL EKRANI - Host yoki Client tanlash
// ───────────────────────────────────────────────────────────────────────────

class WifiRoleScreen extends StatefulWidget {
  const WifiRoleScreen({super.key});

  @override
  State<WifiRoleScreen> createState() => _WifiRoleScreenState();
}

class _WifiRoleScreenState extends State<WifiRoleScreen> {
  final TextEditingController _ipController = TextEditingController();

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<WifiWalkieService>();

    // Ulangan bo'lsa walkie screen ga o'tish
    if (service.connectionState == WifiConnectionState.connected) {
      return const WifiWalkieScreen();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1A237E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A237E),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'WiFi Walkie-Talkie',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              // Status - Yorqin ranglar
              Card(
                elevation: 8,
                color: _getStatusColor(service.connectionState),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      Icon(
                        _getStatusIcon(service.connectionState),
                        size: 56,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        service.statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Yo'riqnoma - Yorqin fon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3949AB), Color(0xFF5C6BC0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info, color: Color(0xFF82B1FF)),
                        const SizedBox(width: 8),
                        Text(
                          'Qo\'llanma:',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _instructionStep('1', 'Host telefon: Mobil tarmoq (Hotspot) yoqing'),
                    _instructionStep('2', 'Client telefon: Host WiFi ga ulaning'),
                    _instructionStep('3', 'Host "Host sifatida ishga tushirish" tugmasini bosing'),
                    _instructionStep('4', 'Client host IP manzilini kiriting va ulaning'),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Host tugmasi - Yorqin sariq
              ElevatedButton.icon(
                onPressed: service.connectionState == WifiConnectionState.waiting
                    ? null
                    : () => _startAsHost(context, service),
                icon: const Icon(Icons.wifi_tethering, color: Colors.black),
                label: const Text(
                  'HOST sifatida ishga tushirish',
                  style: TextStyle(fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: const Color(0xFFFFEA00),
                  elevation: 8,
                  shadowColor: const Color(0xFFFFEA00).withOpacity(0.5),
                ),
              ),
              const SizedBox(height: 16),

              // Client bo'limi - Yorqin TextField
              TextField(
                controller: _ipController,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: InputDecoration(
                  labelText: 'Host IP manzili',
                  hintText: 'Masalan: 192.168.43.1',
                  labelStyle: const TextStyle(color: Color(0xFF82B1FF)),
                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                  prefixIcon: const Icon(Icons.computer, color: Color(0xFF82B1FF)),
                  filled: true,
                  fillColor: const Color(0xFF3949AB),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.paste, color: Color(0xFF82B1FF)),
                    onPressed: () => _pasteIp(context),
                  ),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              // Client tugmasi - Yorqin yashil
              ElevatedButton.icon(
                onPressed: service.connectionState == WifiConnectionState.connecting
                    ? null
                    : () => _startAsClient(context, service),
                icon: const Icon(Icons.wifi, color: Colors.white),
                label: const Text(
                  'CLIENT sifatida ulanish',
                  style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  backgroundColor: const Color(0xFF00E676),
                  elevation: 8,
                  shadowColor: const Color(0xFF00E676).withOpacity(0.5),
                ),
              ),

              const SizedBox(height: 24),

              // O'z IP manzilini ko'rish - Yorqin va ko'rsatish mumkin
              if (service.role == WifiRole.host)
                Card(
                  elevation: 12,
                  color: const Color(0xFFFFEA00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.wifi_tethering, color: Colors.black, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Sizning IP manzilingiz:',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SelectableText(
                            service.hostIpAddress ?? 'Aniqlanmoqda...',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Port: 8888',
                          style: TextStyle(
                            color: Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (service.hostIpAddress == null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.orange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.orange.withOpacity(0.5)),
                            ),
                            child: const Column(
                              children: [
                                Text(
                                  '⚠️ IP aniqlanmadi',
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Odatda: 192.168.43.1\nYoki sozlamalar → WiFi → Hotspot da qo\'ng\'iroq qiling',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.black87,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.copy, size: 14, color: Colors.black54),
                              SizedBox(width: 4),
                              Text(
                                'Nusxalash uchun bosing',
                                style: TextStyle(color: Colors.black54, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  }

  void _pasteIp(BuildContext context) async {
    final data = await Clipboard.getData('text/plain');
    if (data?.text != null) {
      _ipController.text = data!.text!;
    }
  }

  void _startAsHost(BuildContext context, WifiWalkieService service) {
    service.startAsHost();
  }

  void _startAsClient(BuildContext context, WifiWalkieService service) {
    final ip = _ipController.text.trim();
    if (ip.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Iltimos, IP manzilini kiriting')),
      );
      return;
    }
    service.startAsClient(ip);
  }

  Widget _instructionStep(String number, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: Color(0xFF82B1FF),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(WifiConnectionState state) {
    switch (state) {
      case WifiConnectionState.connected:
        return const Color(0xFF00E676);
      case WifiConnectionState.connecting:
      case WifiConnectionState.waiting:
        return const Color(0xFFFFEA00);
      default:
        return const Color(0xFF78909C);
    }
  }

  IconData _getStatusIcon(WifiConnectionState state) {
    switch (state) {
      case WifiConnectionState.connected:
        return Icons.wifi;
      case WifiConnectionState.connecting:
        return Icons.hourglass_top;
      case WifiConnectionState.waiting:
        return Icons.wifi_tethering;
      default:
        return Icons.wifi_off;
    }
  }
}
