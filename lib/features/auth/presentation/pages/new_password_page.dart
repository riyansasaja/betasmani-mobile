import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_dialog.dart';
import '../../data/auth_api.dart';
import '../../data/auth_models.dart';
import '../../../main_navigation/presentation/pages/main_wrapper_page.dart';
import 'device_pending_page.dart';

class NewPasswordPage extends StatefulWidget {
  final AuthApi? api;
  const NewPasswordPage({super.key, this.api, bool isChangePassword = false});
  @override State<NewPasswordPage> createState() => _NewPasswordPageState();
}
class _NewPasswordPageState extends State<NewPasswordPage> {
  final _pin = TextEditingController(); final _confirm = TextEditingController();
  late final AuthApi _api = widget.api ?? AuthApi(); bool _loading = false;
  bool get _valid => RegExp(r'^\d{6}$').hasMatch(_pin.text) && _pin.text != '123456' && _pin.text == _confirm.text;
  Future<void> _save() async {
    if (!_valid) { StatusDialog.show(context, title: 'PIN gagal dibuat', message: 'PIN harus tepat 6 digit angka, tidak boleh 123456, dan konfirmasi harus sama.', isError: true); return; }
    setState(() => _loading = true);
    try { final s = await _api.changeInitialPin(_pin.text, _confirm.text); if (!mounted) return;
      final device = s.device ?? await _api.deviceStatus();
      if (device.status == 'pending' || !device.mobileAccessGranted) { Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => DevicePendingPage(api: _api, code: device.code)), (_) => false); }
      else { Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainWrapperPage(user: s.user)), (_) => false); }
    } on AuthException catch (e) { if (mounted) StatusDialog.show(context, title: 'PIN gagal dibuat', message: e.message, isError: true); }
    finally { if (mounted) setState(() => _loading = false); }
  }
  @override void dispose() { _pin.dispose(); _confirm.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(backgroundColor: AppColors.background, appBar: AppBar(title: const Text('Buat PIN Baru'), backgroundColor: Colors.transparent, elevation: 0), body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const Text('Buat PIN baru sebelum melanjutkan.', textAlign: TextAlign.center), const SizedBox(height: 28), _field('PIN Baru', _pin), const SizedBox(height: 16), _field('Konfirmasi PIN Baru', _confirm), const SizedBox(height: 10), const Text('Tepat 6 digit angka dan tidak boleh 123456.', style: TextStyle(fontSize: 12)), const SizedBox(height: 24), ElevatedButton(onPressed: _loading ? null : _save, child: Text(_loading ? 'Menyimpan...' : 'Simpan PIN Baru'))])));
  Widget _field(String label, TextEditingController c) => TextField(controller: c, obscureText: true, keyboardType: TextInputType.number, maxLength: 6, buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()));
}
