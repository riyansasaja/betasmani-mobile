import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class StatusDialog extends StatelessWidget {
  final String title;
  final String message;
  final bool isError;

  const StatusDialog({
    super.key,
    required this.title,
    required this.message,
    this.isError = true,
  });

  // Helper method biar gampang dipanggil dari halaman mana aja
  static void show(
    BuildContext context, {
    required String title,
    required String message,
    bool isError = true,
  }) {
    showDialog(
      context: context,
      barrierColor: const Color(0x7F292D32),
      builder: (_) => StatusDialog(
        title: title,
        message: message,
        isError: isError,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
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
                border: Border.all(
                  color: isError ? AppColors.errorRed : AppColors.primaryBlue,
                  width: 6,
                ),
              ),
              child: Icon(
                isError ? Icons.priority_high_rounded : Icons.check_rounded,
                size: 56,
                color: isError ? AppColors.errorRed : AppColors.primaryBlue,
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
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}