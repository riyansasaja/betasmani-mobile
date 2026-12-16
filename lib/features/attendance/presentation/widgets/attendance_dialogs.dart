import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AttendanceDialogs {
  /// 1. Pop-up Loading: Memeriksa Koneksi Perangkat
  static void showVerifying(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0x7F292D32),
      builder: (_) => Dialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 88,
                height: 88,
                child: CircularProgressIndicator(
                  strokeWidth: 7,
                  color: AppColors.primaryBlue,
                  backgroundColor: AppColors.primaryBlue.withValues(alpha: 0.2),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Memeriksa Koneksi Perangkat',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Verifikasi Konektivitas Perangkat\npada Jaringan Wi-Fi Kantor',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 2. Pop-up Gagal: Tidak terhubung Wi-Fi Kantor
  static void showWifiFailed(BuildContext context) {
    _showAlertCard(
      context,
      title: 'Presensi Gagal',
      message: 'Perangkat Anda tidak terhubung\nke jaringan Wi-Fi kantor.',
    );
  }

  static void showFailure(BuildContext context, String message, {VoidCallback? onRetry}) {
    _showAlertCard(context, title: 'Presensi Gagal', message: message, onRetry: onRetry);
  }

  /// 3. Pop-up Berhasil: Menampilkan Jam & Badge Status (Tepat Waktu / Terlambat)
  static void showSuccess(
    BuildContext context, {
    required String time,
    String statusLabel = 'Tepat Waktu',
    Color statusColor = AppColors.successGreen,
  }) {
    showDialog(
      context: context,
      barrierColor: const Color(0x7F292D32),
      builder: (_) => Dialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primaryBlue, width: 6),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 56,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Presensi Berhasil',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Anda telah melakukan presensi pada',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusLabel,
                  style: const TextStyle(
                    color: AppColors.background,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 4. Pop-up Sudah Tercatat: Sudah melakukan presensi pada sesi ini
  static void showAlreadyRecorded(BuildContext context) {
    _showAlertCard(
      context,
      title: 'Presensi Sudah Tercatat',
      message:
          'Anda telah melakukan presensi.\nSilakan tunggu hingga jadwal presensi\nberikutnya dibuka.',
    );
  }

  /// Helper internal untuk pop-up tanda seru merah
  static void _showAlertCard(
    BuildContext context, {
    required String title,
    required String message,
    VoidCallback? onRetry,
  }) {
    showDialog(
      context: context,
      barrierColor: const Color(0x7F292D32),
      builder: (_) => Dialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.errorRed, width: 6),
                ),
                child: const Icon(
                  Icons.priority_high_rounded,
                  size: 56,
                  color: AppColors.errorRed,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
                Text(
                  message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onRetry();
                      },
                      child: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
