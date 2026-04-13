import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../bluetooth_service.dart';
import '../services/wifi_service.dart';
import '../services/chat_service.dart';
import 'bluetooth_role_screen.dart';
import 'wifi_role_screen.dart';
import 'chat_role_screen.dart';

class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 40),
              // Logo
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00E676), Color(0xFF00B0FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E676).withOpacity(0.3),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(Icons.radio, size: 48, color: Colors.white),
              ),
              const SizedBox(height: 20),
              const Text(
                'Walkie-Talkie',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ulanish usulini tanlang',
                style: TextStyle(color: Colors.white38, fontSize: 14),
              ),
              const SizedBox(height: 48),

              // Bluetooth
              _ModeCard(
                icon: Icons.bluetooth,
                title: 'Bluetooth',
                subtitle: 'Real-time ovozli aloqa\nWiFi orqali (PTT)',
                color: const Color(0xFF00E676),
                onTap: () => _go(context, ChangeNotifierProvider(
                  create: (_) => WalkieTalkieService(),
                  child: const BluetoothRoleScreen(),
                )),
              ),
              const SizedBox(height: 14),

              // WiFi
              _ModeCard(
                icon: Icons.wifi,
                title: 'WiFi',
                subtitle: 'Real-time ovozli aloqa\nWiFi orqali (PTT)',
                color: const Color(0xFF00B0FF),
                onTap: () => _go(context, ChangeNotifierProvider(
                  create: (_) => WifiWalkieService(),
                  child: const WifiRoleScreen(),
                )),
              ),
              const SizedBox(height: 14),

              // Chat
              _ModeCard(
                icon: Icons.chat_bubble,
                title: 'Chat',
                subtitle: 'Matnli xabar almashish\nWiFi orqali',
                color: const Color(0xFF7C4DFF),
                onTap: () => _go(context, ChangeNotifierProvider(
                  create: (_) => ChatService(),
                  child: const ChatRoleScreen(),
                )),
              ),

              const Spacer(),
              const Text(
                'Har ikki qurilma bir xil WiFi tarmog\'ida bo\'lsin',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white24, fontSize: 12),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _go(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _ModeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF12122A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.45),
                          fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color.withOpacity(0.6), size: 16),
          ],
        ),
      ),
    );
  }
}
