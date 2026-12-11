import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AttendanceStatusRow extends StatelessWidget {
  final String title;
  final String time;
  final String statusLabel;
  final Color statusColor;
  final bool isPending;

  const AttendanceStatusRow({
    super.key,
    required this.title,
    required this.time,
    required this.statusLabel,
    required this.statusColor,
    this.isPending = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor =
        isPending ? AppColors.textSecondary : AppColors.textPrimary;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              // Titik Indikator Warna
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              // Nama Jenis Presensi
              Expanded(
                flex: 4,
                child: Text(
                  title,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              // Jam Presensi
              Expanded(
                flex: 2,
                child: Text(
                  time,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: isPending ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              // Badge Status (Terlambat / Tepat Waktu / Belum)
              Container(
                width: 104,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  statusLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.background,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppColors.borderGray),
      ],
    );
  }
}