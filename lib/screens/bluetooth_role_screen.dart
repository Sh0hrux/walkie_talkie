import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../bluetooth_service.dart';
import 'bluetooth_walkie_screen.dart';

class BluetoothRoleScreen extends StatefulWidget {
  const BluetoothRoleScreen({super.key});

  @override
  State<BluetoothRoleScreen> createState() => _BluetoothRoleScreenState();
}

class _BluetoothRoleScreenState extends State<BluetoothRoleScreen> {
  final TextEditingController _ipController = TextEditingController();

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<WalkieTalkieService>();

    if (service.connectionState == BleConnectionState.connected) {
      return const BluetoothWalkieScreen();
    }

    final isBusy = service.connectionState == BleConnectionState.advertising ||
        service.connectionState == BleConnectionState.connecting;

    return Scaffold(
      backgroundColor: const Color(0xFF004D40),
      appBar: AppBar(
        backgroundColor: const Color(0xFF004D40),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Bluetooth', style: TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFF00E676),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF69F0AE).withOpacity(0.5),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(Icons.settings_input_antenna,
                    size: 60, color: Colors.white),
              ),
              const SizedBox(height: 24),
              const Text(
                'RATSIYA',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 8,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'WiFi orqali ulanish',
                style: TextStyle(color: Color(0xFF69F0AE), fontSize: 14, letterSpacing: 2),
              ),
              const SizedBox(height: 40),

              if (isBusy) ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00695C),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(color: Color(0xFF00E676)),
                      const SizedBox(height: 16),
                      Text(
                        service.statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => service.disconnect(),
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text('Bekor qilish',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),
                // Host IP ko'rsatish
                if (service.role == DeviceRole.host &&
                    service.hostIpAddress != null) ...[
                  const SizedBox(height: 20),
                  Card(
                    color: const Color(0xFFFFEA00),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Text('Sizning IP manzilingiz:',
                              style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          SelectableText(
                            service.hostIpAddress!,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                              letterSpacing: 1,
                            ),
                          ),
                          const Text('Port: 9999',
                              style: TextStyle(color: Colors.black87)),
                          const SizedBox(height: 4),
                          const Text(
                            'Bu IP ni client ga bering',
                            style: TextStyle(color: Colors.black54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ] else ...[
                const Text(
                  'Qurilmangiz rolini tanlang:',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 24),

                // HOST tugmasi
                _RoleButton(
                  icon: Icons.wifi_tethering,
                  label: 'LAN OCHISH',
                  subtitle: 'Boshqa telefon ulanadi',
                  color: const Color(0xFF00C853),
                  borderColor: const Color(0xFF00E676),
                  onTap: () => service.startAsHost(),
                ),
                const SizedBox(height: 24),

                // CLIENT bo'limi
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00695C).withOpacity(0.4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFF00B0FF).withOpacity(0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'QANALA KIRISH',
                        style: TextStyle(
                          color: Color(0xFF00B0FF),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ipController,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Host IP manzili',
                          hintText: '192.168.x.x',
                          labelStyle:
                              const TextStyle(color: Color(0xFF00B0FF)),
                          hintStyle:
                              TextStyle(color: Colors.white.withOpacity(0.4)),
                          prefixIcon: const Icon(Icons.computer,
                              color: Color(0xFF00B0FF)),
                          filled: true,
                          fillColor: const Color(0xFF004D40),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.paste,
                                color: Color(0xFF00B0FF)),
                            onPressed: () async {
                              final d =
                                  await Clipboard.getData('text/plain');
                              if (d?.text != null) {
                                _ipController.text = d!.text!;
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          final ip = _ipController.text.trim();
                          if (ip.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('IP manzilini kiriting')),
                            );
                            return;
                          }
                          service.startAsClient(hostIp: ip);
                        },
                        icon: const Icon(Icons.bluetooth_searching,
                            color: Colors.white),
                        label: const Text('ULANISH',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0091EA),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),

                if (service.statusMessage.isNotEmpty &&
                    service.statusMessage != 'Ulanmagan') ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Text(
                      service.statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ],

              const SizedBox(height: 32),
              const Text(
                'Har ikki telefon bir xil WiFi tarmog\'ida bo\'lishi kerak',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF69F0AE), fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final Color borderColor;
  final VoidCallback onTap;

  const _RoleButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor.withOpacity(0.6), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.4),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: borderColor, size: 28),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: borderColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: TextStyle(
                        color: borderColor.withOpacity(0.7), fontSize: 13)),
              ],
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, color: borderColor, size: 18),
          ],
        ),
      ),
    );
  }
}
