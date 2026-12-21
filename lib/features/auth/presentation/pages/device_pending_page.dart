import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/auth_api.dart';
import '../../data/auth_models.dart';
import '../../../main_navigation/presentation/pages/main_wrapper_page.dart';
import 'login_page.dart';

class DevicePendingPage extends StatefulWidget {
  final AuthApi api;
  final String? code;
  const DevicePendingPage({super.key, required this.api, this.code});
  @override State<DevicePendingPage> createState() => _DevicePendingPageState();
}

class _DevicePendingPageState extends State<DevicePendingPage> {
  Timer? _timer;
  String _status = 'pending';
  @override void initState() { super.initState(); _check(); _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check()); }
  Future<void> _check() async {
    try {
      final device = await widget.api.deviceStatus();
      if (!mounted) return;
      setState(() => _status = device.status);
      if (device.status == 'active' && device.mobileAccessGranted) {
        final name = await widget.api.storage.readUserName();
        final nip = await widget.api.storage.readUserNip();
        final user = AuthUser(id: 0, name: name ?? '', nip: nip ?? '');
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainWrapperPage(user: user)), (_) => false);
      } else if (device.status == 'rejected' || device.status == 'revoked') {
        await widget.api.storage.clearToken();
      }
    } on AuthException catch (e) { if (mounted) setState(() => _status = e.message); }
  }
  @override void dispose() { _timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.pending_actions_rounded, size: 72, color: AppColors.primaryBlue),
      const SizedBox(height: 20), const Text('Perangkat Menunggu Persetujuan', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10), Text(_status == 'pending' ? 'Perangkat ini sedang menunggu persetujuan administrator.' : 'Status perangkat: $_status', textAlign: TextAlign.center),
      if (widget.code != null) ...[const SizedBox(height: 16), Text('Kode perangkat: ${widget.code}', style: const TextStyle(fontWeight: FontWeight.w700))],
      const SizedBox(height: 24), const CircularProgressIndicator(), const SizedBox(height: 24),
      TextButton(onPressed: () async { await widget.api.logout(); if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false); }, child: const Text('Kembali ke login')),
    ]))),
  );
}
