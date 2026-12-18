import 'package:flutter/material.dart';
import '../../data/auth_api.dart';
import '../../data/auth_models.dart';
import '../../../main_navigation/presentation/pages/main_wrapper_page.dart';
import 'login_page.dart';
import 'new_password_page.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override State<SplashPage> createState() => _SplashPageState();
}
class _SplashPageState extends State<SplashPage> {
  @override void initState() { super.initState(); _open(); }
  Future<void> _open() async {
    String? token;
    String? name;
    String? nip;
    bool requiresPinChange = false;
    try {
      final api = AuthApi();
      token = await api.storage.readToken().timeout(const Duration(seconds: 3));
      name = await api.storage.readUserName();
      nip = await api.storage.readUserNip();
      requiresPinChange = await api.storage.readRequiresPinChange();
    } catch (_) {
      token = null;
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => token == null
            ? const LoginPage()
            : requiresPinChange
                ? NewPasswordPage(api: AuthApi())
                : MainWrapperPage(user: AuthUser(id: 0, name: name ?? '', nip: nip ?? '')),
      ),
    );
  }
  @override Widget build(BuildContext context) => const Scaffold(
    backgroundColor: Color(0xFFF8FAFC),
    body: Center(child: CircularProgressIndicator(color: Color(0xFF1769E0))),
  );
}
