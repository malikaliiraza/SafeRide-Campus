/// One student's boarding on one route on one day, recorded by the driver.
///
/// Attendance lives entirely on this device ([AttendanceRepository]): the
/// driver marks a student boarded by tapping their row or by scanning their
/// student ID / digital-pass serial. [method] records which way it was
/// marked — 'manual' for a tap, 'scan' for a QR scan. One student can only
/// be boarded once per route per day; marking again returns the existing
/// record instead of creating a duplicate.
class BoardingRecord {
  const BoardingRecord({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.routeId,
    required this.boardedAt,
    this.method = 'manual',
  });

  /// Repository-assigned id, e.g. "BRD-483920" (see
  /// [AttendanceRepository.nextId]).
  final String id;

  /// The student's id as recorded by the transport office (e.g. the CMS
  /// number), matching [AdminStudent.studentId].
  final String studentId;

  /// The student's name at boarding time, so the record stays readable
  /// even if the office later renames the student.
  final String studentName;

  /// Id of the route the student boarded.
  final String routeId;

  /// When the student boarded.
  final DateTime boardedAt;

  /// 'manual' when the driver tapped the row, 'scan' when the driver
  /// scanned the student's QR code.
  final String method;

  /// "yyyy-MM-dd" for [date] — the key a day's attendance is grouped by.
  static String dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// The day this boarding belongs to, as a "yyyy-MM-dd" key.
  String get dayKey => dateKey(boardedAt);

  BoardingRecord copyWith({
    String? id,
    String? studentId,
    String? studentName,
    String? routeId,
    DateTime? boardedAt,
    String? method,
  }) {
    return BoardingRecord(
      id: id ?? this.id,
      studentId: studentId ?? this.studentId,
      studentName: studentName ?? this.studentName,
      routeId: routeId ?? this.routeId,
      boardedAt: boardedAt ?? this.boardedAt,
      method: method ?? this.method,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'studentId': studentId,
      'studentName': studentName,
      'routeId': routeId,
      'boardedAt': boardedAt.toIso8601String(),
      'method': method,
    };
  }

  factory BoardingRecord.fromJson(Map<String, dynamic> json) {
    return BoardingRecord(
      id: json['id'] as String,
      studentId: json['studentId'] as String,
      studentName: json['studentName'] as String,
      routeId: json['routeId'] as String,
      boardedAt: DateTime.parse(json['boardedAt'] as String),
      method: json['method'] as String? ?? 'manual',
    );
  }
}
