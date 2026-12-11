import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/app_localization.dart';
import '../models/sos_alert.dart';

/// Fires an SOS alert as a local notification on this phone, following
/// [ParentAlertService.notifyArrival]'s pattern.
///
/// The notification is what the student — or anyone holding this phone —
/// actually sees when an SOS is raised. Actually delivering the alert to
/// the university or a parent's own phone (SMS/push) needs a backend, so
/// delivery is roadmap — this service only shows the alert on this phone,
/// and nothing here pretends a message left it.
///
/// Local notifications are Android/iOS only: `flutter_local_notifications`
/// has no web implementation, so on web the alert is recorded in-app and
/// no notification is attempted.
class SosNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _notificationsReady = false;

  /// Prepares local notifications. Safe to call on web — it returns
  /// immediately there. Call once from `main` before the app starts.
  static Future<void> initNotifications() async {
    if (kIsWeb) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    try {
      await _plugin.initialize(settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _notificationsReady = true;
    } catch (_) {
      // Notifications unavailable on this device; alerts still record.
      _notificationsReady = false;
    }
  }

  /// "SOS alert — Medical — Ali Raza on Route A at 07:42. Location
  /// unavailable." The route part is dropped when no route was picked.
  /// Composed in the app's current language.
  String composeSosMessage(SosAlert alert) {
    final l10n = AppLocalizations.current;
    return l10n.sosMessage(
      reasonLabel: alert.reason.label,
      studentName: alert.studentName,
      routeName: alert.routeName,
      time: l10n.timeLabel(alert.triggeredAt),
      locationLabel: alert.locationLabel,
    );
  }

  /// Shows the SOS alert as a local notification on this phone. Returns
  /// true when a notification was actually shown; false on web or when
  /// notifications are unavailable (the alert is still recorded either
  /// way). One active SOS at a time, so the notification id is fixed and
  /// a re-raised alert replaces the previous one.
  Future<bool> notifySos(SosAlert alert) async {
    if (!_notificationsReady) return false;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'saferide_sos',
          'SOS emergency',
          channelDescription: 'Emergency SOS alerts raised from this phone',
          importance: Importance.max,
          priority: Priority.high,
        ),
      );
      await _plugin.show(
        1,
        AppLocalizations.current.sosNotificationTitle,
        composeSosMessage(alert),
        details,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
