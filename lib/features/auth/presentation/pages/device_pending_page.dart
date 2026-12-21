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
  bool _isChecking = false;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
  }

  Future<void> _check() async {
    if (_isChecking || _isLeaving || !mounted) return;
    _isChecking = true;
    try {
      final device = await widget.api.deviceStatus();
      if (!mounted) return;

      // Approval is terminal. The API documentation uses `active`, while
      // some deployments return `success`; mobile_access_granted is the
      // authoritative flag in both responses. Stop polling before entering
      // the mobile flow so the next request cannot use the upgraded token
      // against the pending-device endpoint and return an ability error.
      final approved = device.mobileAccessGranted ||
          device.status == 'active' ||
          device.status == 'success';
      if (approved) {
        _isLeaving = true;
        _timer?.cancel();
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MainWrapperPage()), (_) => false);
      } else if (device.status == 'rejected' || device.status == 'revoked') {
        _timer?.cancel();
        setState(() => _status = device.status);
        await widget.api.storage.clearToken();
      } else {
        setState(() => _status = device.status);
      }

    } on AuthException catch (e) {
      if (mounted && !_isLeaving) setState(() => _status = e.message);
    } finally {
      _isChecking = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _isLeaving = true;
    super.dispose();
  }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.pending_actions_rounded, size: 72, color: AppColors.primaryBlue),
      const SizedBox(height: 20), const Text('Perangkat Menunggu Persetujuan', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10), Text(_status == 'pending' ? 'Perangkat ini sedang menunggu persetujuan administrator.' : 'Status perangkat: $_status', textAlign: TextAlign.center),
      if (widget.code != null) ...[const SizedBox(height: 16), Text('Kode perangkat: ${widget.code}', style: const TextStyle(fontWeight: FontWeight.w700))],
      const SizedBox(height: 24), const CircularProgressIndicator(), const SizedBox(height: 24),
      TextButton(onPressed: () async {
        _isLeaving = true;
        _timer?.cancel();
        await widget.api.logout();
        if (context.mounted) Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
      }, child: const Text('Kembali ke login')),
    ]))),
  );
}
