import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/data/auth_models.dart';
import '../../data/attendance_models.dart';
import '../../data/attendance_repository.dart';
import '../widgets/attendance_status_row.dart';
import '../widgets/attendance_window_card.dart';
import '../../../notifications/data/local_notification_service.dart';

class DashboardPage extends StatefulWidget {
  final AuthUser? user;
  final ValueChanged<bool>? onAttendanceAvailabilityChanged;
  const DashboardPage({super.key, this.user, this.onAttendanceAvailabilityChanged});

  @override
  DashboardPageState createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage> with WidgetsBindingObserver {
  DateTime _now = DateTime.now();
  Timer? _clockTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final AttendanceRepository _repository = AttendanceRepository();
  AttendanceScheduleResponse? _scheduleResponse;
  WorkCalendarDay? _today;
  Object? _error;
  bool _loading = true;
  bool _loadInProgress = false;
  final Map<String, String> _recordedTimes = {};

  void markCurrentAttendance(String time) {
    final next = _nextSchedule;
    if (next == null) return;
    setState(() => _recordedTimes[next.type] = time);
    widget.onAttendanceAvailabilityChanged?.call(nextAvailableAttendance != null);
  }

  Future<void> reload() => _load();

  AttendanceSchedule? get nextAvailableAttendance => _nextSchedule?.available == true ? _nextSchedule : null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          if (_scheduleResponse != null) _now = _now.add(const Duration(seconds: 1));
        });
      }
    });
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted || _loadInProgress) return;
    _loadInProgress = true;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await _repository.load();
      if (!mounted) return;
      setState(() { _scheduleResponse = result.schedules; _today = result.today; _now = result.schedules.serverTime; _recordedTimes..clear()..addAll(result.recordedTimes); _loading = false; });
      await LocalNotificationService.instance.scheduleOpeningNotifications(response: result.schedules, isWorkingDay: result.today?.isWorkingDay ?? true);
      widget.onAttendanceAvailabilityChanged?.call(nextAvailableAttendance != null);
    } catch (error) {
      if (!mounted) return;
      // Pertahankan data yang sudah tampil jika refresh berikutnya gagal.
      // Hanya tampilkan error penuh saat belum pernah berhasil memuat data.
      setState(() {
        if (_scheduleResponse == null) _error = error;
        _loading = false;
      });
      widget.onAttendanceAvailabilityChanged?.call(false);
    } finally {
      _loadInProgress = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _connectivitySubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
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
                        // Header memiliki tinggi tetap; bottom inset tidak perlu
                        // mengurangi ruang konten avatar di dalam header.
                        bottom: false,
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
                                Text(
                                  widget.user?.name.isNotEmpty == true ? widget.user!.name : 'Nama Pegawai',
                                  style: TextStyle(
                                    color: AppColors.background,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'NIP. ${widget.user?.nip.isNotEmpty == true ? widget.user!.nip : '-'}',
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
                      Text(
                        _dateLabel,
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
                      Text(
                        _scheduleResponse == null ? 'Zona Waktu Server' : '${_scheduleResponse!.timezone} (Zona Waktu Server)',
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

                  if (_loading) const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())
                  else if (_error != null) _buildError()
                  else if (_today?.isWorkingDay == false) const Padding(padding: EdgeInsets.all(16), child: Text('Hari ini bukan hari kerja.'))
                  else if (_scheduleResponse?.schedules.isEmpty ?? true) _buildEmptyState()
                  else ..._buildRows(),

                  const SizedBox(height: 24),

                  // Kartu Biru Jendela Presensi
                  if (_error == null && _scheduleResponse?.schedules.isNotEmpty == true)
                    AttendanceWindowCard(schedule: _nextSchedule!),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  AttendanceSchedule? get _nextSchedule {
    final schedules = _scheduleResponse?.schedules ?? const <AttendanceSchedule>[];
    for (final item in schedules) { if (item.available && !_recordedTimes.containsKey(item.type)) return item; }
    for (final item in schedules) { if (item.status == 'upcoming' && !_recordedTimes.containsKey(item.type)) return item; }
    return schedules.isEmpty ? null : schedules.last;
  }

  String get _dateLabel => '${_weekday(_now.weekday)}, ${_now.day} ${_month(_now.month)} ${_now.year}';
  String _weekday(int value) => const ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'][value - 1];
  String _month(int value) => const ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'][value - 1];

  List<Widget> _buildRows() => (_scheduleResponse?.schedules ?? const <AttendanceSchedule>[]).map((item) {
        final recordedTime = _recordedTimes[item.type];
        final isRecorded = recordedTime != null;
        final color = isRecorded || item.status == 'available' ? (item.punctuality == 'late' ? AppColors.errorRed : AppColors.successGreen) : AppColors.disabledGray;
        return AttendanceStatusRow(title: item.label, time: recordedTime ?? (item.status == 'available' ? 'Buka' : '-'), statusLabel: isRecorded ? 'Tercatat' : _statusLabel(item), statusColor: color, isPending: !isRecorded && item.status != 'available');
      }).toList();

  String _statusLabel(AttendanceSchedule item) => item.status == 'available' ? (item.punctuality == 'late' ? 'Terlambat' : 'Tepat Waktu') : item.status == 'upcoming' ? 'Akan Dibuka' : item.status == 'closed' ? 'Ditutup' : 'Dinonaktifkan';
  Widget _buildError() => Padding(padding: const EdgeInsets.all(16), child: Column(children: [const Text('Jadwal presensi gagal dimuat.'), TextButton(onPressed: _load, child: const Text('Coba lagi'))]));
  Widget _buildEmptyState() => const Padding(padding: EdgeInsets.all(16), child: Text('Belum ada jadwal presensi dari server.'));
}
