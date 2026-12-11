import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return SizedBox(
      height: 350,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lengkungan Biru (Paling Bawah)
          Positioned(
            top: -210,
            child: Container(
              width: screenWidth * 1.45,
              height: 530,
              decoration: const BoxDecoration(
                color: AppColors.primaryBlue,
                shape: BoxShape.circle,
              ),
            ),
          ),
          // Lengkungan Kuning (Tengah)
          Positioned(
            top: -230,
            left: -screenWidth * 0.15,
            child: Container(
              width: screenWidth * 1.45,
              height: 530,
              decoration: const BoxDecoration(
                color: AppColors.accentYellow,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 4,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          // Background Putih Atas
          Positioned(
            top: -255,
            child: Container(
              width: screenWidth * 1.45,
              height: 530,
              decoration: const BoxDecoration(
                color: AppColors.background,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 4,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
          // Logo & Judul ESAMANI
          Positioned(
            top: 48,
            child: Column(
              children: [
                // Ganti dengan Image.asset('assets/images/logo_esamani.png', width: 100) jika aset sudah siap
                Image.asset(
                  'assets/images/logo_esamani.png',
                  width: 110,
                  height: 110,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 8),
                const Text(
                  'ESAMANI',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const Text(
                  'Mobile Version 2.0',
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
    );
  }
}