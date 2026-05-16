import 'package:flutter/material.dart';
import 'screens/config_screen.dart';

void main() {
  runApp(const SquatCounterApp());
}

class SquatCounterApp extends StatelessWidget {
  const SquatCounterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Squat Counter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6C63FF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const ConfigScreen(),
    );
  }
}
