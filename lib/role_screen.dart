import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'bluetooth_service.dart';

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<WalkieTalkieService>();
    final isScanning = service.connectionState == BleConnectionState.scanning ||
        service.connectionState == BleConnectionState.advertising ||
        service.connectionState == BleConnectionState.connecting;

    return Scaffold(
      backgroundColor: const Color(0xFF0A1A0A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFF1B5E20),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.settings_input_antenna,
                  size: 60,
                  color: Color(0xFF81C784),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'RATSIYA',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF81C784),
                  letterSpacing: 8,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Bluetooth Walkie-Talkie',
                style: TextStyle(
                  color: Color(0xFF4CAF50),
                  fontSize: 14,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 60),

              if (isScanning) ...[
                // Yuklanish holati
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2A1A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF4CAF50).withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(
                        color: Color(0xFF4CAF50),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        service.statusMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF81C784),
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => service.disconnect(),
                        icon: const Icon(Icons.close, color: Colors.red),
                        label: const Text(
                          'Bekor qilish',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Rol tanlash
                const Text(
                  'Qurilmangiz rolini tanlang:',
                  style: TextStyle(
                    color: Color(0xFF81C784),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 24),

                // HOST tugmasi
                _RoleButton(
                  icon: Icons.wifi_tethering,
                  label: 'LAN OCHISH',
                  subtitle: 'Boshqa telefon ulanadi',
                  color: const Color(0xFF2E7D32),
                  borderColor: const Color(0xFF4CAF50),
                  onTap: () => service.startAsHost(),
                ),
                const SizedBox(height: 16),

                // CLIENT tugmasi
                _RoleButton(
                  icon: Icons.bluetooth_searching,
                  label: 'QANALA KIRISH',
                  subtitle: 'Mavjud kanalga ulanish',
                  color: const Color(0xFF1565C0),
                  borderColor: const Color(0xFF2196F3),
                  onTap: () => service.startAsClient(),
                ),

                const SizedBox(height: 32),
                // Xato xabari
                if (service.statusMessage.isNotEmpty &&
                    service.statusMessage != 'Ulanmagan')
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Text(
                      service.statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
              ],

              const SizedBox(height: 40),
              const Text(
                'Har ikki telefon Bluetooth yoqilgan bo\'lishi kerak',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF4CAF50),
                  fontSize: 12,
                ),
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
                Text(
                  label,
                  style: TextStyle(
                    color: borderColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: borderColor.withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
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
