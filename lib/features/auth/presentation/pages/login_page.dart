import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/status_dialog.dart';
import '../widgets/login_header.dart';
import 'new_password_page.dart';
import '../../../main_navigation/presentation/pages/main_wrapper_page.dart';
import '../../data/auth_api.dart';
import '../../data/auth_models.dart';
import 'device_pending_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _nipController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();

  // State untuk simulasi Rate Limit (Terlalu banyak percobaan)
  int _failedAttempts = 0;
  int _remainingSeconds = 0;
  Timer? _countdownTimer;
  final AuthApi _api = AuthApi();
  bool _isLoading = false;

  bool get _isLocked => _remainingSeconds > 0;

  String get _formattedTime {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _startLockTimer() {
    setState(() {
      _remainingSeconds = 30; // 30 detik
    });

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _failedAttempts = 0;
        });
      } else {
        setState(() {
          _remainingSeconds--;
        });
      }
    });
  }

  Future<void> _handleLogin() async {
    if (_isLocked) return;

    if (_nipController.text.isEmpty || !RegExp(r'^\d{6}$').hasMatch(_pinController.text)) {
      _failedAttempts++;

      if (_failedAttempts >= 5) {
        // Aktifkan state Error Limit setelah 5x gagal
        _startLockTimer();
      } else {
        StatusDialog.show(
          context,
          title: 'Login Gagal',
          message: 'NIP atau PIN harus diisi. PIN harus tepat 6 digit.',
          isError: true,
        );
      }
      return;
    }
    setState(() => _isLoading = true);
    try {
      final session = await _api.login(nip: _nipController.text, pin: _pinController.text);
      if (!mounted) return;
      if (session.requiresPinChange) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => NewPasswordPage(api: _api)));
              } else if (session.device?.status == 'rejected' || session.device?.status == 'revoked') {
        throw const AuthException('Perangkat tidak diizinkan menggunakan aplikasi.');
              } else if (session.device != null &&
                  (session.device!.mobileAccessGranted ||
                      session.device!.status == 'active' ||
                      session.device!.status == 'success')) {
                // A token already marked as mobile must not call
                // device-status: that endpoint is only for the limited
                // pending-device token and the backend rejects mobile tokens.
                if (!session.device!.mobileAccessGranted) {
                  await _api.deviceStatus();
                }
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => MainWrapperPage(user: session.user)));
              } else {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => DevicePendingPage(api: _api, code: session.device?.code)));
      }
    } on AuthException catch (e) {
      if (mounted) StatusDialog.show(context, title: 'Login Gagal', message: e.message, isError: true);
    } catch (_) {
      if (mounted) {
        StatusDialog.show(
          context,
          title: 'Login Gagal',
          message: 'Terjadi kesalahan saat menghubungi server.',
          isError: true,
        );
      }
    } finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nipController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LoginHeader(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Label NIP
                    const Row(
                      children: [
                        Icon(Icons.person_outline_rounded,
                            size: 20, color: AppColors.textPrimary),
                        SizedBox(width: 8),
                        Text(
                          'NIP',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Input NIP
                    TextField(
                      controller: _nipController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Masukkan NIP',
                        hintStyle: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.borderGray),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.primaryBlue, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Label PIN
                    const Row(
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 20, color: AppColors.textPrimary),
                        SizedBox(width: 8),
                        Text(
                          'PIN',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Input PIN
                    TextField(
                      controller: _pinController,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Masukkan PIN 6 digit',
                        hintStyle: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.borderGray),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                              color: AppColors.primaryBlue, width: 1.5),
                        ),
                      ),
                    ),

                    // Bantuan PIN
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const NewPasswordPage()),
                          );
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        child: const Text(
                          'Lupa PIN?',
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Tombol Masuk (Berubah otomatis saat state Limit aktif)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLocked || _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          disabledBackgroundColor: AppColors.disabledGray,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: AppColors.background,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _isLoading ? 'Memproses...' : (_isLocked ? 'Masuk ($_formattedTime)' : 'Masuk'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    // Banner Peringatan Rate Limit (Muncul saat _isLocked == true)
                    if (_isLocked) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 18),
                        decoration: BoxDecoration(
                          color: AppColors.infoBannerBlue,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26000000),
                              blurRadius: 4,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_rounded,
                              color: AppColors.primaryBlue,
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Terlalu banyak percobaan.\nSilakan coba lagi dalam $_formattedTime',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
