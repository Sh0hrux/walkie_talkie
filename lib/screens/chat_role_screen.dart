import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class ChatRoleScreen extends StatefulWidget {
  const ChatRoleScreen({super.key});

  @override
  State<ChatRoleScreen> createState() => _ChatRoleScreenState();
}

class _ChatRoleScreenState extends State<ChatRoleScreen> {
  final TextEditingController _ipController = TextEditingController();

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = context.watch<ChatService>();

    if (service.connectionState == ChatConnectionState.connected) {
      return const ChatScreen();
    }

    final isBusy = service.connectionState == ChatConnectionState.waiting ||
        service.connectionState == ChatConnectionState.connecting;

    return Scaffold(
      backgroundColor: const Color(0xFF1B1B2F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B1B2F),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Chat', style: TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              // Icon
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFF7C4DFF),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7C4DFF).withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(Icons.chat_bubble, size: 50, color: Colors.white),
              ),
              const SizedBox(height: 20),
              const Text(
                'CHAT',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 6,
                ),
              ),
              const SizedBox(height: 40),

              if (isBusy) ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D2D44),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(color: Color(0xFF7C4DFF)),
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
                        label: const Text('Bekor', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ),
                if (service.role == ChatRole.host && service.hostIpAddress != null) ...[
                  const SizedBox(height: 20),
                  _IpCard(ip: service.hostIpAddress!, port: kChatPort),
                ],
              ] else ...[
                // HOST
                _ActionButton(
                  icon: Icons.dns,
                  label: 'HOST ochish',
                  color: const Color(0xFF7C4DFF),
                  onTap: () => service.startAsHost(),
                ),
                const SizedBox(height: 24),

                // CLIENT
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2D2D44),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'ULANISH',
                        style: TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _ipController,
                        style: const TextStyle(color: Colors.white),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Host IP manzili',
                          hintText: '192.168.x.x',
                          labelStyle: const TextStyle(color: Color(0xFF00E5FF)),
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                          prefixIcon: const Icon(Icons.computer, color: Color(0xFF00E5FF)),
                          filled: true,
                          fillColor: const Color(0xFF1B1B2F),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.paste, color: Color(0xFF00E5FF)),
                            onPressed: () async {
                              final d = await Clipboard.getData('text/plain');
                              if (d?.text != null) _ipController.text = d!.text!;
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
                              const SnackBar(content: Text('IP manzilini kiriting')),
                            );
                            return;
                          }
                          service.startAsClient(ip);
                        },
                        icon: const Icon(Icons.login, color: Colors.white),
                        label: const Text('Ulanish',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          foregroundColor: Colors.black,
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
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Text(
                      service.statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _IpCard extends StatelessWidget {
  final String ip;
  final int port;
  const _IpCard({required this.ip, required this.port});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF7C4DFF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text('Sizning IP manzilingiz:',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 8),
            SelectableText(ip,
                style: const TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
            Text('Port: $port',
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            const Text('Bu IP ni do\'stingizga bering',
                style: TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionButton(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.5), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.3), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1)),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}
