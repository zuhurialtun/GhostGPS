import 'package:flutter/material.dart';

import 'screens/permission_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ghost GPS',
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA), // Light Blue-Grey
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2962FF), // Accent Blue
          primary: const Color(0xFF2962FF),
          secondary: const Color(0xFF00B0FF),
          surface: Colors.white,
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1A237E), // Dark Blue Text
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(color: Color(0xFF1A237E), fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 0.5),
          iconTheme: IconThemeData(color: Color(0xFF2962FF)),
        ),
        useMaterial3: true,
      ),
      home: const PermissionScreen(),
    );
  }
}
