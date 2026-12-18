import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../../attendance/presentation/widgets/attendance_dialogs.dart';
import '../../../history/presentation/pages/riwayat_page.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../help/presentation/pages/bantuan_page.dart';
import '../../../auth/data/auth_api.dart';
import '../../../auth/data/auth_models.dart';
import '../../../dashboard/data/attendance_repository.dart';
import '../../../network/data/network_models.dart';
import 'package:uuid/uuid.dart';

class MainWrapperPage extends StatefulWidget {
  final AuthUser? user;

  const MainWrapperPage({super.key, this.user});

  @override
  State<MainWrapperPage> createState() => _MainWrapperPageState();
}

class _MainWrapperPageState extends State<MainWrapperPage> {
  int _selectedIndex = 0;
  bool _attendanceAvailable = false;
  final _dashboardKey = GlobalKey<DashboardPageState>();
          final AttendanceRepository _attendanceRepository = AttendanceRepository();
          String? _idempotencyKey;

  // Placeholder halaman lain sebelum dislicing
late final List<Widget> _pages = [
    DashboardPage(user: widget.user, key: _dashboardKey, onAttendanceAvailabilityChanged: (available) => setState(() => _attendanceAvailable = available)),
    RiwayatPage(
      onBackToHome: () => setState(() => _selectedIndex = 0),
    ),
    AkunPage(
      onBackToHome: () => setState(() => _selectedIndex = 0),
      api: AuthApi(),
      user: widget.user,
    ),
    BantuanPage(
      onBackToHome: () => setState(() => _selectedIndex = 0),
    ),
  ];

  Future<void> _onPresensiPressed() async {
    AttendanceDialogs.showVerifying(context);
            final schedule = _dashboardKey.currentState?.nextAvailableAttendance;
            if (schedule == null) { Navigator.pop(context); return; }
            _idempotencyKey ??= const Uuid().v4();
            try {
              final result = await _attendanceRepository.validateAndSubmit(type: schedule.type, idempotencyKey: _idempotencyKey);
              if (!mounted) return;
              Navigator.pop(context);
              _idempotencyKey = null;
              if (result.replayed) {
                AttendanceDialogs.showAlreadyRecorded(context);
              } else {
                final recordedAt = result.recordedAt?.toLocal();
                final time = recordedAt == null ? '-' : '${recordedAt.hour.toString().padLeft(2, '0')}:${recordedAt.minute.toString().padLeft(2, '0')}:${recordedAt.second.toString().padLeft(2, '0')}';
                AttendanceDialogs.showSuccess(context, time: time, statusLabel: result.punctuality == 'late' ? 'Terlambat' : 'Tepat Waktu', statusColor: result.punctuality == 'late' ? AppColors.errorRed : AppColors.successGreen);
                _dashboardKey.currentState?.markCurrentAttendance(time);
              }
            } on NetworkException catch (error) {
              if (mounted) {
                Navigator.pop(context);
                AttendanceDialogs.showFailure(context, _networkMessage(error), onRetry: _onPresensiPressed);
              }
            } on AuthException catch (error) {
              if (mounted) {
                // A retry validates the network again and therefore receives
                // a new proof. It must not reuse the previous idempotency key,
                // otherwise the server correctly returns 409 for a changed
                // payload under the same key.
                if (error.statusCode == 409 && error.code == 'ATTENDANCE_ALREADY_EXISTS') {
                  _idempotencyKey = null;
                  Navigator.pop(context);
                  AttendanceDialogs.showAlreadyRecorded(context);
                  await _dashboardKey.currentState?.reload();
                  return;
                }
                if (error.statusCode == 409) _idempotencyKey = null;
                Navigator.pop(context);
                AttendanceDialogs.showFailure(context, _authMessage(error), onRetry: error.statusCode == 409 || error.statusCode == 429 ? _onPresensiPressed : null);
              }
            }
  }

  String _networkMessage(NetworkException error) => switch (error.code) {
        NetworkError.verifierUnreachable => 'Verifier kantor tidak terjangkau. Periksa Wi-Fi kantor lalu coba lagi.',
        NetworkError.wrongSatker => 'Perangkat terhubung ke Wi-Fi satker lain. Hubungkan ke jaringan kantor yang benar lalu coba lagi.',
        NetworkError.internetUnavailable => 'Koneksi internet bermasalah. Periksa koneksi internet lalu coba lagi.',
        NetworkError.invalidProof => 'Bukti jaringan sudah kedaluwarsa. Silakan coba lagi.',
        NetworkError.timeout => 'Verifikasi jaringan melewati batas waktu. Silakan coba lagi.',
        NetworkError.server => 'Validasi jaringan gagal diproses. Silakan coba lagi.',
      };

  String _authMessage(AuthException error) => switch (error.statusCode) {
        401 => 'Sesi Anda telah berakhir. Silakan masuk kembali.',
        409 => 'Permintaan presensi berubah. Silakan coba lagi.',
        429 => 'Terlalu banyak percobaan. Silakan coba lagi sebentar.',
        _ => 'Presensi gagal diproses. Silakan coba lagi.',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBody: true,
      body: _pages[_selectedIndex],
      // Tombol Bulat Sidik Jari di Tengah
      floatingActionButton: SizedBox(
        width: 62,
        height: 62,
        child: FloatingActionButton(
          onPressed: _attendanceAvailable ? _onPresensiPressed : null,
          backgroundColor: AppColors.background,
          elevation: 4,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.primaryBlue, width: 4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Image.asset(
              'assets/images/logo_esamani.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      // Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(14),
            topRight: Radius.circular(14),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x26000000),
              blurRadius: 6,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 62,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(
                  index: 0,
                  icon: Icons.home_rounded,
                  label: 'Beranda',
                ),
                _buildNavItem(
                  index: 1,
                  icon: Icons.history_rounded,
                  label: 'Riwayat',
                ),
                // Ruang kosong di tengah untuk label "Presensi" di bawah FAB
                const SizedBox(
                  width: 64,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Presensi',
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildNavItem(
                  index: 2,
                  icon: Icons.person_outline_rounded,
                  label: 'Akun',
                ),
                _buildNavItem(
                  index: 3,
                  icon: Icons.help_outline_rounded,
                  label: 'Bantuan',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _selectedIndex == index;
    final color = isSelected ? AppColors.primaryBlue : AppColors.textSecondary;

    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
