import 'package:flutter/material.dart';
import 'features/auth/presentation/pages/splash_page.dart';

void main() {
  runApp(const EsamaniApp());
}

class EsamaniApp extends StatelessWidget {
  const EsamaniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ESAMANI Mobile',
      theme: ThemeData(
        fontFamily: 'Plus Jakarta Sans', // Aktifkan setelah font ditambahkan di pubspec.yaml
        useMaterial3: true,
      ),
      home: const SplashPage(),
    );
  }
}
