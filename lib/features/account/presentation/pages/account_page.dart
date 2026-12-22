import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../auth/presentation/pages/new_password_page.dart';
import '../widgets/logout_confirm_dialog.dart';
import '../../../auth/data/auth_api.dart';
import '../../../auth/data/auth_models.dart';
import '../../../notifications/data/local_notification_service.dart';
import '../../../dashboard/data/attendance_repository.dart';

class AkunPage extends StatefulWidget {
  final VoidCallback? onBackToHome;
  final AuthApi? api;
  final AuthUser? user;

  const AkunPage({super.key, this.onBackToHome, this.api, this.user});

  @override
  State<AkunPage> createState() => _AkunPageState();
}

class _AkunPageState extends State<AkunPage> {
  bool _notificationsEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
  }

  Future<void> _loadNotificationPreference() async {
    final enabled = await LocalNotificationService.instance.isEnabled();
    if (mounted) setState(() => _notificationsEnabled = enabled);
  }

  Future<void> _toggleNotifications(bool value) async {
    if (value) {
      final granted = await LocalNotificationService.instance.requestPermission();
      if (!granted) {
        if (mounted) setState(() => _notificationsEnabled = false);
        return;
      }
    }
    await LocalNotificationService.instance.setEnabled(value);
    if (value) {
      try {
        final result = await AttendanceRepository().load();
        await LocalNotificationService.instance.scheduleOpeningNotifications(
          response: result.schedules,
          isWorkingDay: result.today?.isWorkingDay ?? true,
        );
      } catch (_) {
        // The preference remains enabled; the next dashboard refresh retries scheduling.
      }
    }
    if (mounted) setState(() => _notificationsEnabled = value);
  }

  void _handleLogout(BuildContext context) {
    LogoutConfirmDialog.show(
      context,
      onConfirm: () async {
        await (widget.api ?? AuthApi()).logout();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
          (route) => false,
        );
      },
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
                        'Pengaturan Akun',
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
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 100),
              child: Column(
                children: [
                  // Avatar Profil + Tombol Edit Kecil
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 74,
                        height: 74,
                        decoration: const BoxDecoration(
                          color: Color(0xFFD9E2EC),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          size: 46,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1F000000),
                                blurRadius: 3,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.edit_square,
                            size: 16,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Nama Pegawai
                  Text(
                    widget.user?.name.isNotEmpty == true ? widget.user!.name : 'Nama Pegawai',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),

                  // NIP
                  Text(
                    'NIP. ${widget.user?.nip.isNotEmpty == true ? widget.user!.nip : '-'}',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.borderGray,
                  ),

                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.notifications_outlined, color: AppColors.textPrimary),
                    title: const Text('Notifikasi jam absensi'),
                    subtitle: const Text('Beritahu saat jam absensi dibuka'),
                    trailing: Switch(value: _notificationsEnabled, onChanged: _toggleNotifications),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.borderGray),

                  // Menu 1: Ubah Password
                  _buildMenuItem(
                    icon: Icons.lock_outline_rounded,
                    label: 'Ubah Password',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NewPasswordPage(api: widget.api),
                        ),
                      );
                    },
                  ),

                  // Menu 2: Logout
                  _buildMenuItem(
                    icon: Icons.logout_rounded,
                    label: 'Logout',
                    isDestructive: true,
                    showTrailingArrow: false,
                    onTap: () => _handleLogout(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isDestructive = false,
    bool showTrailingArrow = true,
  }) {
    final itemColor =
        isDestructive ? AppColors.errorRed : AppColors.textPrimary;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            child: Row(
              children: [
                Icon(icon, size: 22, color: itemColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: itemColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (showTrailingArrow)
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: AppColors.primaryBlue,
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
