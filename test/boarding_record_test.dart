import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/attendance/models/boarding_record.dart';

void main() {
  final record = BoardingRecord(
    id: 'BRD-483920',
    studentId: 'F24-BSSE-0068',
    studentName: 'Ali Raza',
    routeId: 'route-a',
    boardedAt: DateTime(2026, 12, 5, 7, 42),
    method: 'scan',
  );

  test('JSON round-trip keeps every field', () {
    final restored = BoardingRecord.fromJson(record.toJson());
    expect(restored.id, 'BRD-483920');
    expect(restored.studentId, 'F24-BSSE-0068');
    expect(restored.studentName, 'Ali Raza');
    expect(restored.routeId, 'route-a');
    expect(restored.boardedAt, DateTime(2026, 12, 5, 7, 42));
    expect(restored.method, 'scan');
  });

  test('method defaults to manual when the stored JSON omits it', () {
    final json = record.toJson()..remove('method');
    expect(BoardingRecord.fromJson(json).method, 'manual');
  });

  test('dateKey formats yyyy-MM-dd with zero padding', () {
    expect(BoardingRecord.dateKey(DateTime(2026, 1, 5)), '2026-01-05');
    expect(BoardingRecord.dateKey(DateTime(2026, 12, 25)), '2026-12-25');
    expect(record.dayKey, '2026-12-05');
  });

  test('copyWith changes only the given fields', () {
    final changed = record.copyWith(method: 'manual');
    expect(changed.method, 'manual');
    expect(changed.id, record.id);
    expect(changed.studentId, record.studentId);
    expect(changed.boardedAt, record.boardedAt);
  });
}
