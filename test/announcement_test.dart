import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/core/app_theme.dart';
import 'package:saferide_campus/features/announcements/models/announcement.dart';

void main() {
  test('JSON round-trip keeps every field', () {
    final announcement = Announcement(
      id: 'ANN-483920',
      title: 'Route A delayed 15 minutes (Sample)',
      body: 'The Route A bus is running about 15 minutes late.',
      kind: AnnouncementKind.delay,
      routeId: 'route-a',
      routeName: 'Route A',
      postedAt: DateTime(2026, 12, 8, 7, 42),
    );

    final restored = Announcement.fromJson(announcement.toJson());

    expect(restored.id, 'ANN-483920');
    expect(restored.title, 'Route A delayed 15 minutes (Sample)');
    expect(restored.body, 'The Route A bus is running about 15 minutes late.');
    expect(restored.kind, AnnouncementKind.delay);
    expect(restored.routeId, 'route-a');
    expect(restored.routeName, 'Route A');
    expect(restored.postedAt, DateTime(2026, 12, 8, 7, 42));
  });

  test('JSON round-trip keeps a general notice with no route', () {
    final announcement = Announcement(
      id: 'ANN-483921',
      title: 'Semester bus passes are ready (Sample)',
      body: 'Collect your digital bus pass from the transport office.',
      kind: AnnouncementKind.general,
      postedAt: DateTime(2026, 12, 8, 5, 0),
    );

    final restored = Announcement.fromJson(announcement.toJson());

    expect(restored.kind, AnnouncementKind.general);
    expect(restored.routeId, isNull);
    expect(restored.routeName, isNull);
  });

  test('every kind has its label', () {
    expect(AnnouncementKind.general.label, 'General notice');
    expect(AnnouncementKind.delay.label, 'Delay alert');
    expect(AnnouncementKind.routeChange.label, 'Route change');
    expect(AnnouncementKind.urgent.label, 'Urgent alert');
  });

  test('every kind has its theme colour', () {
    expect(AnnouncementKind.general.color, AppTheme.onTimeGreen);
    expect(AnnouncementKind.delay.color, AppTheme.alertAmber);
    expect(AnnouncementKind.routeChange.color, AppTheme.primaryTeal);
    expect(AnnouncementKind.urgent.color, AppTheme.dangerRed);
  });

  test('fromJson throws on a bad kind', () {
    expect(
      () => Announcement.fromJson(<String, Object>{
        'id': 'ANN-483922',
        'title': 'Bad kind',
        'body': 'This kind does not exist.',
        'kind': 'not-a-kind',
        'postedAt': DateTime(2026, 12, 8, 7, 42).toIso8601String(),
      }),
      throwsStateError,
    );
  });

  test('fromJson throws on a missing title', () {
    expect(
      () => Announcement.fromJson(<String, Object>{
        'id': 'ANN-483923',
        'body': 'No title here.',
        'kind': 'general',
        'postedAt': DateTime(2026, 12, 8, 7, 42).toIso8601String(),
      }),
      throwsA(isA<TypeError>()),
    );
  });

  test('copyWith changes only the given fields', () {
    final announcement = Announcement(
      id: 'ANN-483924',
      title: 'Original title',
      body: 'Original body.',
      kind: AnnouncementKind.general,
      postedAt: DateTime(2026, 12, 8, 7, 42),
    );

    final updated = announcement.copyWith(
      title: 'New title',
      kind: AnnouncementKind.urgent,
    );

    expect(updated.id, 'ANN-483924');
    expect(updated.title, 'New title');
    expect(updated.body, 'Original body.');
    expect(updated.kind, AnnouncementKind.urgent);
  });
}
