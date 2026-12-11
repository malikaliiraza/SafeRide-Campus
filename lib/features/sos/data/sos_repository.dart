import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/app_localization.dart';
import '../models/sos_alert.dart';

/// Persists SOS emergency alerts on this device, so the alert history
/// survives restarts with no account or backend.
///
/// Only one alert can be active at a time — raising another SOS while one
/// is active returns the existing alert, never a duplicate. A corrupt
/// stored entry is skipped, never a crash. There is no delivery to another
/// phone: the alert is recorded here and shown as a local notification,
/// and sending it to the university or a parent's own phone is roadmap.
class SosRepository extends ChangeNotifier {
  SosRepository();

  static const String alertsKey = 'saferide_sos_alerts_v1';

  List<SosAlert> _alerts = <SosAlert>[];

  List<SosAlert> get alerts => List.unmodifiable(_alerts);

  /// The currently open alert, or null when none is active.
  SosAlert? get activeAlert {
    for (final alert in _alerts) {
      if (alert.status == SosStatus.active) return alert;
    }
    return null;
  }

  /// All alerts, newest first.
  List<SosAlert> get history {
    final sorted = <SosAlert>[..._alerts];
    sorted.sort((a, b) => b.triggeredAt.compareTo(a.triggeredAt));
    return List.unmodifiable(sorted);
  }

  /// Loads the stored alerts. Call once at startup.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _alerts = _decodeList(prefs.getString(alertsKey));
    notifyListeners();
  }

  /// A corrupt stored entry loads as an empty list, never a crash; a
  /// single bad alert is dropped rather than wiping the whole list.
  List<SosAlert> _decodeList(String? raw) {
    if (raw == null) return <SosAlert>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <SosAlert>[];
      final items = <SosAlert>[];
      for (final entry in decoded) {
        try {
          if (entry is Map<String, dynamic>) {
            items.add(SosAlert.fromJson(entry));
          }
        } catch (_) {
          // One bad alert must not wipe the rest of the list.
        }
      }
      return items;
    } catch (_) {
      return <SosAlert>[];
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      alertsKey,
      jsonEncode(_alerts.map((alert) => alert.toJson()).toList()),
    );
  }

  /// Next id for a new alert, e.g. "SOS-483920": the prefix plus six
  /// digits from the current time, so ids are unique in practice.
  String nextId() {
    final millis = DateTime.now().millisecondsSinceEpoch % 1000000;
    return 'SOS-${millis.toString().padLeft(6, '0')}';
  }

  /// Raises an SOS alert. Idempotent while one is active: raising another
  /// SOS before the open one is resolved or cancelled returns the
  /// existing alert and stores nothing new.
  Future<SosAlert> triggerAlert({
    required SosReason reason,
    String studentName = 'Student',
    String? routeId,
    String? routeName,
    String? note,
    double? latitude,
    double? longitude,
    double? accuracy,
  }) async {
    final existing = activeAlert;
    if (existing != null) return existing;
    final name = studentName.trim();
    final detail = note?.trim();
    final alert = SosAlert(
      id: nextId(),
      studentName:
          name.isEmpty ? AppLocalizations.current.sosDefaultStudentName : name,
      routeId: routeId,
      routeName: routeName,
      reason: reason,
      note: detail == null || detail.isEmpty ? null : detail,
      latitude: latitude,
      longitude: longitude,
      accuracy: accuracy,
      triggeredAt: DateTime.now(),
    );
    _alerts = <SosAlert>[alert, ..._alerts];
    await _persist();
    notifyListeners();
    return alert;
  }

  /// Marks the alert resolved — help arrived. A no-op when the id is
  /// unknown or the alert is no longer active.
  Future<void> resolveAlert(String id) async {
    await _closeAlert(id, SosStatus.resolved);
  }

  /// Cancels the alert — a false alarm. A no-op when the id is unknown
  /// or the alert is no longer active.
  Future<void> cancelAlert(String id) async {
    await _closeAlert(id, SosStatus.cancelled);
  }

  Future<void> _closeAlert(String id, SosStatus status) async {
    final index = _alerts.indexWhere(
      (alert) => alert.id == id && alert.status == SosStatus.active,
    );
    if (index == -1) return;
    final closed = _alerts[index].copyWith(
      status: status,
      resolvedAt: DateTime.now(),
    );
    _alerts = <SosAlert>[..._alerts]..[index] = closed;
    await _persist();
    notifyListeners();
  }
}
