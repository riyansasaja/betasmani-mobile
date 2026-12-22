import 'package:flutter/material.dart';
import 'dart:async';
import 'features/auth/presentation/pages/splash_page.dart';
import 'features/notifications/data/local_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(LocalNotificationService.instance.initialize());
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
