import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../dashboard/presentation/widgets/attendance_status_row.dart';
import 'pilih_tanggal_page.dart';

class RiwayatPage extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const RiwayatPage({super.key, this.onBackToHome});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  // Default sesuai desain Figma: Senin, 04 November 2026 (atau disesuaikan tahun berjalan)
  DateTime _selectedDate = DateTime(2026, 11, 4);

  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  String get _formattedShortDate {
    final day = _selectedDate.day.toString().padLeft(2, '0');
    final month = _monthNames[_selectedDate.month - 1];
    return '$day $month ${_selectedDate.year}';
  }

  String get _formattedFullDate {
    final dayName = _dayNames[_selectedDate.weekday - 1];
    return '$dayName, $_formattedShortDate';
  }

  Future<void> _openDatePicker() async {
    final pickedDate = await Navigator.push<DateTime>(
      context,
      MaterialPageRoute(
        builder: (_) => PilihTanggalPage(initialDate: _selectedDate),
      ),
    );

    if (pickedDate != null && mounted) {
      setState(() {
        _selectedDate = pickedDate;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header Biru Melengkung
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 18),
            decoration: const BoxDecoration(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.only(top: 8, left: 8, right: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColors.background,
                        size: 20,
                      ),
                      onPressed: widget.onBackToHome ?? () {},
                    ),
                    const Expanded(
                      child: Text(
                        'Riwayat Presensi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.background,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
            ),
          ),

          // Konten Utama
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih Tanggal Presensi',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Input Box Tanggal (Bisa Diklik)
                  InkWell(
                    onTap: _openDatePicker,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.borderGray),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formattedShortDate,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            color: AppColors.primaryBlue,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tekan untuk memilih tanggal lainnya',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Judul Tanggal Terpilih + Garis Biru
                  Row(
                    children: [
                      Text(
                        _formattedFullDate,
                        style: const TextStyle(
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

                  // Detail Presensi pada Tanggal Terpilih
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}