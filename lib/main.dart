import 'package:flutter/material.dart';

void main() {
  runApp(const YarikApp());
}

class YarikApp extends StatelessWidget {
  const YarikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.rocket_launch, color: Colors.cyanAccent, size: 72),
                SizedBox(height: 24),
                Text(
                  'Привет! Это первое приложение Ярика для айфона',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
