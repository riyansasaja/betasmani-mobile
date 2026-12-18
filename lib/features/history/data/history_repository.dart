import '../../auth/data/auth_api.dart';

class AttendanceHistoryItem {
  final String workDate;
  final String type;
  final DateTime? recordedAt;
  final String status;

  const AttendanceHistoryItem({
    required this.workDate,
    required this.type,
    required this.recordedAt,
    required this.status,
  });

  factory AttendanceHistoryItem.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryItem(
      workDate: json['work_date'] as String? ?? '',
      type: json['type'] as String? ?? '',
      recordedAt: DateTime.tryParse(json['recorded_at'] as String? ?? ''),
      status: json['status'] as String? ?? '',
    );
  }
}

class HistoryRepository {
  final AuthApi api;

  HistoryRepository({AuthApi? api}) : api = api ?? AuthApi();

  Future<List<AttendanceHistoryItem>> loadForDate(DateTime date) async {
    final response = await api.attendanceHistory(date: date);
    final items = _extractItems(response);
    final result = items
        .map((item) => AttendanceHistoryItem.fromJson(item))
        .where((item) => item.type.isNotEmpty)
        .toList();

    const order = {
      'datang': 0,
      'keluar_istirahat': 1,
      'kembali_istirahat': 2,
      'pulang': 3,
    };
    result.sort((a, b) {
      final typeOrder = (order[a.type] ?? 99).compareTo(order[b.type] ?? 99);
      if (typeOrder != 0) return typeOrder;
      return (a.recordedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(b.recordedAt ?? DateTime.fromMillisecondsSinceEpoch(0));
    });
    return result;
  }

  List<Map<String, dynamic>> _extractItems(Map<String, dynamic> response) {
    final rawData = response['data'];
    final data = rawData is Map ? rawData.cast<String, dynamic>() : const <String, dynamic>{};
    final rawItems = rawData is List
        ? rawData
        : data['attendances'] ?? data['items'] ?? data['data'] ?? response['attendances'] ?? const [];
    if (rawItems is! List) return const [];
    return rawItems
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList();
  }
}
