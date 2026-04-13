import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../bluetooth_service.dart';

// ───────────────────────────────────────────────────────────────────────────
// BLUETOOTH WALKIE SCREEN - Gaplashish oynasi
// ───────────────────────────────────────────────────────────────────────────

class BluetoothWalkieScreen extends StatefulWidget {
  const BluetoothWalkieScreen({super.key});

  @override
  State<BluetoothWalkieScreen> createState() => _BluetoothWalkieScreenState();
}

class _BluetoothWalkieScreenState extends State<BluetoothWalkieScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  Timer? _signalTimer;
  int _signalBars = 3;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Signal kuchini simulyatsiya qilish
    _signalTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      setState(() {
        _signalBars = 2 + (DateTime.now().millisecond % 2);
      });
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _signalTimer?.cancel();
    super.dispose();
  }

  void _onTalkStart(WalkieTalkieService service) {
    HapticFeedback.heavyImpact();
    service.startTalking();
    _pulseController.repeat(reverse: true);
  }

  void _onTalkEnd(WalkieTalkieService service) {
    HapticFeedback.lightImpact();
    service.stopTalking();
    _pulseController.stop();
    _pulseController.reset();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<WalkieTalkieService>();
    final isTalking = service.talkState == TalkState.talking;
    final isReceiving = service.talkState == TalkState.receiving;

    return Scaffold(
      backgroundColor: const Color(0xFF004D40),
      body: SafeArea(
        child: Column(
          children: [
            // ── Yuqori panel ────────────────────────────────────────────
            _TopBar(
              service: service,
              signalBars: _signalBars,
            ),

            const Spacer(),

            // ── Holat ko'rsatgich ────────────────────────────────────────
            _StatusIndicator(
              isTalking: isTalking,
              isReceiving: isReceiving,
            ),

            const SizedBox(height: 40),

            // ── Asosiy PTT tugmasi ───────────────────────────────────────
            GestureDetector(
              onTapDown: service.isMuted
                  ? null
                  : (_) => _onTalkStart(service),
              onTapUp: isTalking ? (_) => _onTalkEnd(service) : null,
              onTapCancel: isTalking ? () => _onTalkEnd(service) : null,
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: isTalking ? _pulseAnimation.value : 1.0,
                    child: child,
                  );
                },
                child: _PTTButton(
                  isTalking: isTalking,
                  isReceiving: isReceiving,
                  isMuted: service.isMuted,
                ),
              ),
            ),

            const SizedBox(height: 16),
            const Text(
              'BOSIB TURING — GAPING',
              style: TextStyle(
                color: Color(0xFF4CAF50),
                fontSize: 12,
                letterSpacing: 3,
              ),
            ),

            const Spacer(),

            // ── Pastki boshqaruv ─────────────────────────────────────────
            _BottomControls(service: service),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ─── Yuqori panel ─────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final WalkieTalkieService service;
  final int signalBars;

  const _TopBar({required this.service, required this.signalBars});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Signal kuchi - Yorqin yashil
          Row(
            children: List.generate(4, (i) => Container(
              width: 4,
              height: 8 + (i * 4.0),
              margin: const EdgeInsets.symmetric(horizontal: 1),
              decoration: BoxDecoration(
                color: i < signalBars
                    ? const Color(0xFF00E676)
                    : const Color(0xFF00695C),
                borderRadius: BorderRadius.circular(2),
              ),
            )),
          ),
          const SizedBox(width: 8),
          const Text(
            'BT',
            style: TextStyle(color: Color(0xFF00E676), fontSize: 10, fontWeight: FontWeight.bold),
          ),

          const Spacer(),

          // Kanal nomi
          Column(
            children: [
              Text(
                service.role == DeviceRole.host ? 'HOST' : 'CLIENT',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),
              Text(
                service.connectedDeviceName ?? '---',
                style: const TextStyle(
                  color: Color(0xFF00E676),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Batareya
          const Icon(Icons.battery_full, color: Color(0xFF00E676), size: 20),
          const SizedBox(width: 4),

          // Sozlamalar
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 22),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF00695C),
                  title: const Text('Uzilish', style: TextStyle(color: Colors.white)),
                  content: const Text(
                    'Kanaldan chiqib ketasizmi?',
                    style: TextStyle(color: Colors.white70),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Bekor', style: TextStyle(color: Color(0xFF00E676))),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        service.disconnect();
                      },
                      child: const Text('Chiqish', style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─── Holat indikatori ─────────────────────────────────────────────────────────
class _StatusIndicator extends StatelessWidget {
  final bool isTalking;
  final bool isReceiving;

  const _StatusIndicator({required this.isTalking, required this.isReceiving});

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;
    IconData icon;

    if (isTalking) {
      color = const Color(0xFFFF1744);
      text = 'GAPIRMOQDA...';
      icon = Icons.mic;
    } else if (isReceiving) {
      color = const Color(0xFF00B0FF);
      text = 'QABUL QILINMOQDA...';
      icon = Icons.volume_up;
    } else {
      color = const Color(0xFF00E676);
      text = 'TAYYOR';
      icon = Icons.radio;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── PTT Tugmasi ───────────────────────────────────────────────────────────────
class _PTTButton extends StatelessWidget {
  final bool isTalking;
  final bool isReceiving;
  final bool isMuted;

  const _PTTButton({
    required this.isTalking,
    required this.isReceiving,
    required this.isMuted,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color borderColor;
    Color iconColor;
    IconData icon;

    if (isMuted) {
      bgColor = const Color(0xFF37474F);
      borderColor = const Color(0xFF78909C);
      iconColor = const Color(0xFFB0BEC5);
      icon = Icons.mic_off;
    } else if (isTalking) {
      bgColor = const Color(0xFFFF1744);
      borderColor = const Color(0xFFFF5252);
      iconColor = Colors.white;
      icon = Icons.mic;
    } else if (isReceiving) {
      bgColor = const Color(0xFF0091EA);
      borderColor = const Color(0xFF00B0FF);
      iconColor = Colors.white;
      icon = Icons.volume_up;
    } else {
      bgColor = const Color(0xFF00C853);
      borderColor = const Color(0xFF00E676);
      iconColor = Colors.white;
      icon = Icons.mic_none;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 180,
      height: 180,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 3),
        boxShadow: [
          BoxShadow(
            color: borderColor.withOpacity(isTalking ? 0.5 : 0.2),
            blurRadius: isTalking ? 30 : 15,
            spreadRadius: isTalking ? 10 : 2,
          ),
        ],
      ),
      child: Icon(icon, size: 80, color: iconColor),
    );
  }
}

// ─── Pastki boshqaruv ─────────────────────────────────────────────────────────
class _BottomControls extends StatelessWidget {
  final WalkieTalkieService service;

  const _BottomControls({required this.service});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Mikrofon o'chir
          _ControlButton(
            icon: service.isMuted ? Icons.mic_off : Icons.mic,
            label: service.isMuted ? 'Yoqish' : 'O\'chirish',
            color: service.isMuted ? const Color(0xFFFF1744) : const Color(0xFF00E676),
            onTap: service.toggleMute,
          ),

          // Ovoz balandligi
          _ControlButton(
            icon: Icons.volume_up,
            label: 'Ovoz',
            color: const Color(0xFF00E676),
            onTap: () {
              // Ovoz balandligini boshqarish
            },
          ),

          // Ma'lumot
          _ControlButton(
            icon: Icons.info_outline,
            label: 'Ma\'lumot',
            color: const Color(0xFF00E676),
            onTap: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF00695C),
                  title: const Text('Ulanish', style: TextStyle(color: Colors.white)),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow('Rol', service.role == DeviceRole.host ? 'Host' : 'Client'),
                      _InfoRow('Qurilma', service.connectedDeviceName ?? '---'),
                      _InfoRow('Holat', 'Ulangan ✅'),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('OK', style: TextStyle(color: Color(0xFF00E676))),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

Widget _InfoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Text('$label: ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Color(0xFF00E676))),
      ],
    ),
  );
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(color: color.withOpacity(0.8), fontSize: 11),
          ),
        ],
      ),
    );
  }
}
