import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../dashboard/presentation/widgets/attendance_status_row.dart';
import '../../data/history_repository.dart';
import '../../../auth/data/auth_models.dart';
import 'pilih_tanggal_page.dart';

class RiwayatPage extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const RiwayatPage({super.key, this.onBackToHome});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  DateTime _selectedDate = DateTime.now();
  final HistoryRepository _repository = HistoryRepository();
  List<AttendanceHistoryItem> _items = const [];
  bool _isLoading = true;
  String? _errorMessage;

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

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final items = await _repository.loadForDate(_selectedDate);
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _items = const [];
        _isLoading = false;
        _errorMessage = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = const [];
        _isLoading = false;
        _errorMessage = 'Riwayat presensi gagal dimuat.';
      });
    }
  }

  AttendanceHistoryItem? _itemFor(String type) {
    for (final item in _items) {
      if (item.type == type) return item;
    }
    return null;
  }

  String _timeOf(AttendanceHistoryItem? item) {
    final value = item?.recordedAt?.toLocal();
    if (value == null) return '-';
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  String _statusLabel(AttendanceHistoryItem? item) {
    if (item == null) return 'Belum';
    final status = item.status.toLowerCase();
    if (status.contains('late') || status.contains('terlambat')) return 'Terlambat';
    if (status.contains('on_time') || status.contains('tepat')) return 'Tepat Waktu';
    return item.status.isEmpty ? 'Tercatat' : item.status;
  }

  Color _statusColor(AttendanceHistoryItem? item) {
    if (item == null) return AppColors.disabledGray;
    return _statusLabel(item) == 'Terlambat' ? AppColors.errorRed : AppColors.successGreen;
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
      await _loadHistory();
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

                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_errorMessage != null)
                    _buildMessage(_errorMessage!, true)
                  else ...[
                    _buildRow('Datang', 'datang'),
                    _buildRow('Istirahat', 'keluar_istirahat'),
                    _buildRow('Kembali Istirahat', 'kembali_istirahat'),
                    _buildRow('Pulang', 'pulang'),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String title, String type) {
    final item = _itemFor(type);
    return AttendanceStatusRow(
      title: title,
      time: _timeOf(item),
      statusLabel: _statusLabel(item),
      statusColor: _statusColor(item),
      isPending: item == null,
    );
  }

  Widget _buildMessage(String message, bool retryable) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            if (retryable)
              TextButton(onPressed: _loadHistory, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }
}
