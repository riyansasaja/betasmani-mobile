import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class AttendanceWindowCard extends StatefulWidget {
  const AttendanceWindowCard({super.key});

  @override
  State<AttendanceWindowCard> createState() => _AttendanceWindowCardState();
}

class _AttendanceWindowCardState extends State<AttendanceWindowCard> {
  Timer? _timer;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Menentukan judul jendela & sisa waktu berdasarkan aturan:
  /// 12:00 - 12:29 -> Jendela Presensi Istirahat (batas 12:30)
  /// 12:30 - 13:00 -> Jendela Presensi Kembali Istirahat (batas 13:00)
  ({String title, Duration remaining, bool isActive}) _getWindowStatus() {
    final startIstirahat = DateTime(_now.year, _now.month, _now.day, 12, 0, 0);
    final midIstirahat = DateTime(_now.year, _now.month, _now.day, 12, 30, 0);
    final endIstirahat = DateTime(_now.year, _now.month, _now.day, 13, 0, 0);

    if (!_now.isBefore(startIstirahat) && _now.isBefore(midIstirahat)) {
      // 12:00:00 - 12:29:59 -> Masuk Presensi Istirahat
      return (
        title: 'Jendela Presensi Istirahat',
        remaining: midIstirahat.difference(_now),
        isActive: true,
      );
    } else if (!_now.isBefore(midIstirahat) && _now.isBefore(endIstirahat)) {
      // 12:30:00 - 12:59:59 -> Masuk Presensi Kembali Istirahat
      return (
        title: 'Jendela Presensi Kembali Istirahat',
        remaining: endIstirahat.difference(_now),
        isActive: true,
      );
    } else if (_now.isBefore(startIstirahat)) {
      // Sebelum jam 12:00 -> Hitung mundur menuju pembukaan Jendela Istirahat (12:00)
      return (
        title: 'Jendela Presensi Istirahat (12:00 - 13:00)',
        remaining: startIstirahat.difference(_now),
        isActive: false,
      );
    } else {
      // Lewat jam 13:00
      return (
        title: 'Jendela Presensi Istirahat Ditutup',
        remaining: Duration.zero,
        isActive: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _getWindowStatus();
    final totalSeconds = status.remaining.inSeconds;

    final hours = (totalSeconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            status.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            status.isActive
                ? 'Sisa waktu:'
                : (totalSeconds > 0 ? 'Dibuka dalam:' : 'Sesi istirahat selesai'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTimeUnit(hours, 'jam'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  ':',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _buildTimeUnit(minutes, 'menit'),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  ':',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _buildTimeUnit(seconds, 'detik'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeUnit(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}