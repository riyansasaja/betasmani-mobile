import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/notifications/attendance_notification_service.dart';

class BantuanPage extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const BantuanPage({super.key, this.onBackToHome});

  @override
  State<BantuanPage> createState() => _BantuanPageState();
}

class _BantuanPageState extends State<BantuanPage> {
  bool _notificationsEnabled = AttendanceNotificationService.instance.isEnabled;

  void _copyToClipboard(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label ($value) berhasil disalin'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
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
                        'Bantuan',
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
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hubungi Kami di:',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Item 1: WhatsApp
                  _buildContactItem(
                    icon: Icons.chat_outlined,
                    prefix: 'Whatsapp di ',
                    contactValue: '0821-9292-7800',
                    onTap: () => _copyToClipboard(
                      context,
                      'Nomor WhatsApp',
                      '0821-9292-7800',
                    ),
                  ),

                  // Item 2: Email
                  _buildContactItem(
                    icon: Icons.mail_outline_rounded,
                    prefix: 'Email di ',
                    contactValue: 'pta.manado@gmail.com',
                    onTap: () => _copyToClipboard(
                      context,
                      'Alamat Email',
                      'pta.manado@gmail.com',
                    ),
                  ),

                  const SizedBox(height: 16),
                  const Divider(height: 1, thickness: 1, color: AppColors.borderGray),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    secondary: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary),
                    title: const Text('Notifikasi periode absen', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    subtitle: const Text('Ingatkan saat periode presensi dibuka', style: TextStyle(fontSize: 12)),
                    value: _notificationsEnabled,
                    activeColor: AppColors.primaryBlue,
                    onChanged: (value) async {
                      final enabled = await AttendanceNotificationService.instance.setEnabled(value);
                      if (!mounted) return;
                      setState(() => _notificationsEnabled = enabled ? value : false);
                      if (value && !enabled) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Izin notifikasi belum diberikan.')));
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactItem({
    required IconData icon,
    required String prefix,
    required String contactValue,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: prefix,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        TextSpan(
                          text: contactValue,
                          style: const TextStyle(
                            color: AppColors.primaryBlue,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          color: AppColors.borderGray,
        ),
      ],
    );
  }
}
