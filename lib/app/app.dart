
import 'package:flutter/material.dart';

import '../features/welcome/welcome_screen.dart';

class UtsApp extends StatelessWidget {
  const UtsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UTS Mobile',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2456B8),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
      ),

      home: const WelcomeScreen(),
    );
  }
}
