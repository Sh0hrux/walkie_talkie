import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'bluetooth_service.dart';
import 'role_screen.dart';
import 'walkie_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<WalkieTalkieService>();

    if (service.connectionState == BleConnectionState.connected) {
      return const WalkieScreen();
    }

    return const RoleScreen();
  }
}
