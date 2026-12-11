import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../widgets/attendance_status_row.dart';
import '../widgets/attendance_window_card.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String get _formattedClock {
    final h = _now.hour.toString().padLeft(2, '0');
    final m = _now.minute.toString().padLeft(2, '0');
    final s = _now.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          children: [
            // Header Biru + Kartu Jam Melayang
            Stack(
              clipBehavior: Clip.none,
              children: [
                // Background Biru Atas
                Container(
                  width: double.infinity,
                  height: 285,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Watermark Vertikal "ESAMANI" di sisi kiri
                      Positioned(
                        left: -48,
                        top: 110,
                        child: Transform.rotate(
                          angle: math.pi / 2,
                          child: const Text(
                            'ESAMANI',
                            style: TextStyle(
                              color: Color(0x26F5F7FB),
                              fontSize: 40,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2,
                            ),
                          ),
                        ),
                      ),
                      // Watermark Gambar Logo di sisi kanan atas
                      Positioned(
                        right: -35,
                        top: 55,
                        child: Opacity(
                          opacity: 0.15,
                          child: ColorFiltered(
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                            child: Image.asset(
                              'assets/images/logo_esamani.png',
                              width: 185,
                              height: 185,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      // Konten Avatar, Nama & NIP (Diturunkan agar tidak mepet atas)
                      SafeArea(
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 64),
                            child: Column(
                              children: [
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD9E2EC),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.person_rounded,
                                    size: 42,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'Nama Pegawai',
                                  style: TextStyle(
                                    color: AppColors.background,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                const Text(
                                  'NIP. 123456789012345678',
                                  style: TextStyle(
                                    color: AppColors.background,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Kartu Putih Jam Server (Melayang di batas biru & putih)
                Container(
                  margin: const EdgeInsets.only(top: 230, left: 16, right: 16),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 6,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Kamis, 29 Oktober 2026',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formattedClock,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'WITA (Zona Waktu Server)',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Bagian Urutan Presensi Hari Ini
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text(
                        'Urutan Presensi Hari Ini',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  const AttendanceStatusRow(
                    title: 'Datang',
                    time: '08:15',
                    statusLabel: 'Terlambat',
                    statusColor: AppColors.errorRed,
                  ),
                  const AttendanceStatusRow(
                    title: 'Istirahat',
                    time: '12:15',
                    statusLabel: 'Tepat Waktu',
                    statusColor: AppColors.successGreen,
                  ),
                  const AttendanceStatusRow(
                    title: 'Kembali Istirahat',
                    time: '-',
                    statusLabel: 'Belum',
                    statusColor: AppColors.disabledGray,
                    isPending: true,
                  ),
                  const AttendanceStatusRow(
                    title: 'Pulang',
                    time: '-',
                    statusLabel: 'Belum',
                    statusColor: AppColors.disabledGray,
                    isPending: true,
                  ),

                  const SizedBox(height: 24),

                  // Kartu Biru Jendela Presensi
                  const AttendanceWindowCard(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}