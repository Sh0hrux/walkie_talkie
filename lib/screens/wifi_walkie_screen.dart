import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/wifi_service.dart';

class WifiWalkieScreen extends StatefulWidget {
  const WifiWalkieScreen({super.key});

  @override
  State<WifiWalkieScreen> createState() => _WifiWalkieScreenState();
}

class _WifiWalkieScreenState extends State<WifiWalkieScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  Timer? _signalTimer;
  int _signalBars = 3;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _signalTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() => _signalBars = 2 + (DateTime.now().millisecond % 2));
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _signalTimer?.cancel();
    super.dispose();
  }

  void _onTalkStart(WifiWalkieService service) {
    HapticFeedback.heavyImpact();
    service.startTalking();
    _pulseCtrl.repeat(reverse: true);
  }

  void _onTalkEnd(WifiWalkieService service) {
    HapticFeedback.lightImpact();
    service.stopTalking();
    _pulseCtrl.stop();
    _pulseCtrl.reset();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<WifiWalkieService>();
    final isTalking = service.talkState == TalkState.talking;
    final isReceiving = service.talkState == TalkState.receiving;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2A),
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────────────────
            _TopBar(service: service, signalBars: _signalBars),

            const Spacer(),

            // ── Status ───────────────────────────────────────────────────
            _StatusBadge(isTalking: isTalking, isReceiving: isReceiving),

            const SizedBox(height: 40),

            // ── PTT tugma ────────────────────────────────────────────────
            GestureDetector(
              onTapDown: service.isMuted ? null : (_) => _onTalkStart(service),
              onTapUp: isTalking ? (_) => _onTalkEnd(service) : null,
              onTapCancel: isTalking ? () => _onTalkEnd(service) : null,
              child: AnimatedBuilder(
                animation: _pulseAnim,
                builder: (_, child) => Transform.scale(
                  scale: isTalking ? _pulseAnim.value : 1.0,
                  child: child,
                ),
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
                color: Color(0xFF00B0FF),
                fontSize: 12,
                letterSpacing: 3,
              ),
            ),

            const Spacer(),

            // ── Mute tugma ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.only(bottom: 32),
              child: GestureDetector(
                onTap: service.toggleMute,
                child: Column(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: service.isMuted
                            ? const Color(0xFFFF1744).withOpacity(0.2)
                            : const Color(0xFF00B0FF).withOpacity(0.15),
                        border: Border.all(
                          color: service.isMuted
                              ? const Color(0xFFFF1744)
                              : const Color(0xFF00B0FF).withOpacity(0.5),
                        ),
                      ),
                      child: Icon(
                        service.isMuted ? Icons.mic_off : Icons.mic,
                        color: service.isMuted
                            ? const Color(0xFFFF1744)
                            : const Color(0xFF00B0FF),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      service.isMuted ? 'Yoqish' : "O'chirish",
                      style: TextStyle(
                        color: service.isMuted
                            ? const Color(0xFFFF1744)
                            : const Color(0xFF00B0FF),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final WifiWalkieService service;
  final int signalBars;
  const _TopBar({required this.service, required this.signalBars});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Signal
          Row(
            children: List.generate(
              4,
              (i) => Container(
                width: 4,
                height: 8 + i * 4.0,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: i < signalBars
                      ? const Color(0xFF00B0FF)
                      : const Color(0xFF1A3A5C),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Text('WiFi',
              style: TextStyle(
                  color: Color(0xFF00B0FF),
                  fontSize: 10,
                  fontWeight: FontWeight.bold)),

          const Spacer(),

          Column(
            children: [
              Text(
                service.role == WifiRole.host ? 'HOST' : 'CLIENT',
                style: const TextStyle(
                    color: Colors.white, fontSize: 11, letterSpacing: 2),
              ),
              Text(
                service.connectedDeviceName ?? '---',
                style: const TextStyle(
                    color: Color(0xFF00B0FF),
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
              ),
            ],
          ),

          const Spacer(),

          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 22),
            onPressed: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                backgroundColor: const Color(0xFF1A3A5C),
                title: const Text('Uzilish',
                    style: TextStyle(color: Colors.white)),
                content: const Text('Kanaldan chiqasizmi?',
                    style: TextStyle(color: Colors.white70)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Bekor',
                          style: TextStyle(color: Color(0xFF00B0FF)))),
                  TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        service.disconnect();
                      },
                      child: const Text('Chiqish',
                          style: TextStyle(color: Colors.redAccent))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool isTalking;
  final bool isReceiving;
  const _StatusBadge({required this.isTalking, required this.isReceiving});

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String text;
    final IconData icon;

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
      icon = Icons.wifi;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2)),
        ],
      ),
    );
  }
}

class _PTTButton extends StatelessWidget {
  final bool isTalking;
  final bool isReceiving;
  final bool isMuted;
  const _PTTButton(
      {required this.isTalking,
      required this.isReceiving,
      required this.isMuted});

  @override
  Widget build(BuildContext context) {
    final Color bg, border;
    final IconData icon;

    if (isMuted) {
      bg = const Color(0xFF37474F);
      border = const Color(0xFF78909C);
      icon = Icons.mic_off;
    } else if (isTalking) {
      bg = const Color(0xFFFF1744);
      border = const Color(0xFFFF5252);
      icon = Icons.mic;
    } else if (isReceiving) {
      bg = const Color(0xFF0091EA);
      border = const Color(0xFF00B0FF);
      icon = Icons.volume_up;
    } else {
      bg = const Color(0xFF0277BD);
      border = const Color(0xFF00B0FF);
      icon = Icons.mic_none;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 180,
      height: 180,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 3),
        boxShadow: [
          BoxShadow(
            color: border.withOpacity(isTalking ? 0.5 : 0.2),
            blurRadius: isTalking ? 30 : 15,
            spreadRadius: isTalking ? 10 : 2,
          ),
        ],
      ),
      child: Icon(icon, size: 80, color: Colors.white),
    );
  }
}
