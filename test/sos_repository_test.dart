import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/sos/data/sos_repository.dart';
import 'package:saferide_campus/features/sos/models/sos_alert.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('starts empty with no active alert', () async {
    final sos = SosRepository();
    await sos.load();
    expect(sos.alerts, isEmpty);
    expect(sos.activeAlert, isNull);
    expect(sos.history, isEmpty);
  });

  test('triggered alert is active, persists, and loads back', () async {
    final sos = SosRepository();
    await sos.load();
    final alert = await sos.triggerAlert(
      reason: SosReason.medical,
      studentName: 'Ali Raza',
      routeId: 'route-a',
      routeName: 'Route A',
      latitude: 31.5204,
      longitude: 74.3587,
      accuracy: 12,
    );

    expect(alert.status, SosStatus.active);
    expect(alert.id, matches(RegExp(r'^SOS-\d{6}$')));
    expect(sos.activeAlert?.id, alert.id);
    expect(sos.history.length, 1);

    final reloaded = SosRepository();
    await reloaded.load();
    expect(reloaded.activeAlert?.id, alert.id);
    expect(reloaded.activeAlert?.reason, SosReason.medical);
    expect(reloaded.activeAlert?.studentName, 'Ali Raza');
    expect(reloaded.activeAlert?.routeName, 'Route A');
    expect(reloaded.activeAlert?.latitude, 31.5204);
  });

  test('blank name and note fall back to Student and no note', () async {
    final sos = SosRepository();
    await sos.load();
    final alert = await sos.triggerAlert(reason: SosReason.other);

    expect(alert.studentName, 'Student');
    expect(alert.note, isNull);
    expect(alert.routeId, isNull);
    expect(alert.locationLabel, 'Location unavailable');
  });

  test('triggering while one is active is idempotent', () async {
    final sos = SosRepository();
    await sos.load();
    final first = await sos.triggerAlert(reason: SosReason.accident);
    final second = await sos.triggerAlert(
      reason: SosReason.medical,
      studentName: 'Sara Ahmed',
    );

    expect(second.id, first.id);
    expect(second.reason, SosReason.accident);
    expect(sos.alerts.length, 1);
    expect(sos.history.length, 1);
  });

  test('a new alert can be raised after the previous one is resolved',
      () async {
    final sos = SosRepository();
    await sos.load();
    final first = await sos.triggerAlert(reason: SosReason.accident);
    await sos.resolveAlert(first.id);
    final second = await sos.triggerAlert(reason: SosReason.medical);

    expect(second.id, isNot(first.id));
    expect(sos.alerts.length, 2);
    expect(sos.activeAlert?.id, second.id);
  });

  test('resolveAlert ends the alert and stamps the resolved time', () async {
    final sos = SosRepository();
    await sos.load();
    final alert = await sos.triggerAlert(reason: SosReason.breakdown);

    await sos.resolveAlert(alert.id);
    expect(sos.activeAlert, isNull);
    expect(sos.history.first.status, SosStatus.resolved);
    expect(sos.history.first.resolvedAt, isNotNull);

    // Resolving again is a no-op, not a crash.
    await sos.resolveAlert(alert.id);
    expect(sos.history.length, 1);
    expect(sos.history.first.status, SosStatus.resolved);
  });

  test('cancelAlert marks the alert cancelled', () async {
    final sos = SosRepository();
    await sos.load();
    final alert = await sos.triggerAlert(reason: SosReason.other);

    await sos.cancelAlert(alert.id);
    expect(sos.activeAlert, isNull);
    expect(sos.history.first.status, SosStatus.cancelled);
    expect(sos.history.first.resolvedAt, isNotNull);
  });

  test('resolving or cancelling an unknown id is a no-op', () async {
    final sos = SosRepository();
    await sos.load();
    final alert = await sos.triggerAlert(reason: SosReason.medical);

    await sos.resolveAlert('SOS-999999');
    await sos.cancelAlert('SOS-999999');
    expect(sos.activeAlert?.id, alert.id);
    expect(sos.history.length, 1);
  });

  test('history is newest first', () async {
    final sos = SosRepository();
    await sos.load();
    final first = await sos.triggerAlert(reason: SosReason.accident);
    await sos.resolveAlert(first.id);
    // A small delay so the second alert's triggeredAt is strictly newer.
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final second = await sos.triggerAlert(reason: SosReason.medical);

    expect(sos.history.map((alert) => alert.id).toList(),
        <String>[second.id, first.id]);
  });

  test('corrupt stored JSON loads as empty, and a bad entry is skipped',
      () async {
    final good = SosAlert(
      id: 'SOS-483920',
      studentName: 'Ali Raza',
      reason: SosReason.medical,
      triggeredAt: DateTime(2026, 12, 6, 7, 42),
    );
    SharedPreferences.setMockInitialValues(<String, Object>{
      SosRepository.alertsKey: jsonEncode(<Object>[
        good.toJson(),
        'not-an-alert',
        <String, Object>{'id': 'missing-fields'},
        <String, Object>{
          'id': 'SOS-483921',
          'reason': 'not-a-reason',
          'triggeredAt': DateTime(2026, 12, 6, 7, 43).toIso8601String(),
          'status': 'active',
        },
      ]),
    });
    final sos = SosRepository();
    await sos.load();
    expect(sos.alerts.length, 1);
    expect(sos.alerts.first.studentName, 'Ali Raza');
    expect(sos.activeAlert?.id, 'SOS-483920');

    SharedPreferences.setMockInitialValues(<String, Object>{
      SosRepository.alertsKey: 'not-json',
    });
    final broken = SosRepository();
    await broken.load();
    expect(broken.alerts, isEmpty);
  });

  test('nextId looks like SOS- plus six digits', () {
    final sos = SosRepository();
    expect(sos.nextId(), matches(RegExp(r'^SOS-\d{6}$')));
  });
}
