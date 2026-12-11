import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../dashboard/presentation/pages/dashboard_page.dart';
import '../../../attendance/presentation/widgets/attendance_dialogs.dart';
import '../../../history/presentation/pages/riwayat_page.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../help/presentation/pages/bantuan_page.dart';
import '../../../auth/data/auth_api.dart';

class MainWrapperPage extends StatefulWidget {
  const MainWrapperPage({super.key});

  @override
  State<MainWrapperPage> createState() => _MainWrapperPageState();
}

class _MainWrapperPageState extends State<MainWrapperPage> {
  int _selectedIndex = 0;
  bool _attendanceAvailable = false;
  final _dashboardKey = GlobalKey<DashboardPageState>();

  // Placeholder halaman lain sebelum dislicing
late final List<Widget> _pages = [
    DashboardPage(key: _dashboardKey, onAttendanceAvailabilityChanged: (available) => setState(() => _attendanceAvailable = available)),
    RiwayatPage(
      onBackToHome: () => setState(() => _selectedIndex = 0),
    ),
    AkunPage(
      onBackToHome: () => setState(() => _selectedIndex = 0),
      api: AuthApi(),
    ),
    BantuanPage(
      onBackToHome: () => setState(() => _selectedIndex = 0),
    ),
  ];

int _simulasiStep = 0;

  Future<void> _onPresensiPressed() async {
    // 1. Tampilkan pop-up Memeriksa Koneksi Perangkat
    AttendanceDialogs.showVerifying(context);

    // Simulasi delay pengecekan koneksi 1.5 detik
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    Navigator.pop(context); // Tutup dialog loading

    // 2. Tampilkan hasil sesuai simulasi berurutan
    final now = DateTime.now();
    final jamSekarang =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';

    if (_simulasiStep == 0) {
      AttendanceDialogs.showSuccess(context, time: jamSekarang);
      _dashboardKey.currentState?.markCurrentAttendance(jamSekarang);
      _simulasiStep = 1;
    } else if (_simulasiStep == 1) {
      AttendanceDialogs.showAlreadyRecorded(context);
      _simulasiStep = 2;
    } else {
      AttendanceDialogs.showWifiFailed(context);
      _simulasiStep = 0;
    }
  }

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
