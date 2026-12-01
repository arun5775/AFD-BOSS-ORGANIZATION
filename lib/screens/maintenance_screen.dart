import 'package:flutter/material.dart';

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.warning_amber_rounded,
                size: 64,
                color: Color(0xFFFFB300),
              ),
              SizedBox(height: 24),
              Text(
                'SYSTEM MAINTENANCE',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text(
                'Our quantum servers are being upgraded',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Color(0xFF9E9E9E)),
              ),
              SizedBox(height: 32),
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Maintenance in progress...',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}