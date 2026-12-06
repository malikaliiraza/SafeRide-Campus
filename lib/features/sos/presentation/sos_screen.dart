import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../routes/data/models/bus_route.dart';
import '../../routes/data/repositories/route_repository.dart';
import '../../tracking/location_service.dart';
import '../data/sos_repository.dart';
import '../domain/sos_notification_service.dart';
import '../models/sos_alert.dart';

/// SOS emergency screen: a big red button that raises an alert.
///
/// Tapping the button opens a confirm sheet — the student picks a reason,
/// optionally a route and a name, and sends. The phone's GPS position is
/// captured best-effort: when GPS fails the alert still goes out, with
/// "Location unavailable" shown honestly. While an alert is active the
/// screen shows it with its reason, route, time, location and elapsed
/// time, plus Cancel (with a confirm) and Resolve. Below is the alert
/// history, newest first.
///
/// The alert is recorded on this device and shown as a notification here.
/// Sending it to the university or a parent's own phone needs a backend —
/// roadmap.
class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  final SosNotificationService _notifications = SosNotificationService();
  final LocationService _location = const LocationService();
  Timer? _elapsedTimer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    // Refresh the "Xm ago" label while an alert is active.
    _elapsedTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    super.dispose();
  }

  String _timeLabel(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _elapsedLabel(DateTime from) {
    final minutes = DateTime.now().difference(from).inMinutes;
    if (minutes < 1) return 'just now';
    if (minutes == 1) return '1 min ago';
    return '$minutes min ago';
  }

  Future<void> _openConfirmSheet() async {
    final routes = context.read<RouteRepository>().routes;
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _SosConfirmSheet(
        routes: routes,
        sending: _sending,
        onSend: ({
          required SosReason reason,
          String? routeId,
          String? routeName,
          required String studentName,
          String? note,
        }) async {
          await _sendSos(
            reason: reason,
            routeId: routeId,
            routeName: routeName,
            studentName: studentName,
            note: note,
          );
          if (sheetContext.mounted) {
            Navigator.of(sheetContext).pop(true);
          }
        },
      ),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('SOS alert raised — recorded on this phone.'),
        ),
      );
    }
  }

  Future<void> _sendSos({
    required SosReason reason,
    String? routeId,
    String? routeName,
    required String studentName,
    String? note,
  }) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      // Best-effort GPS: null when permission is denied or there is no
      // fix — the alert still goes out, without a position.
      final position = await _location.currentPosition();
      if (!mounted) return;
      final repository = context.read<SosRepository>();
      final alert = await repository.triggerAlert(
        reason: reason,
        studentName: studentName,
        routeId: routeId,
        routeName: routeName,
        note: note,
        latitude: position?.latitude,
        longitude: position?.longitude,
      );
      await _notifications.notifySos(alert);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _cancelAlert(SosAlert alert) async {
    final cancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel SOS alert?'),
        content: Text(
          'The ${alert.reason.label.toLowerCase()} alert raised at '
          '${_timeLabel(alert.triggeredAt)} will be marked cancelled. '
          'Only cancel a false alarm.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep alert'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, cancel'),
          ),
        ],
      ),
    );
    if (cancel == true && mounted) {
      await context.read<SosRepository>().cancelAlert(alert.id);
    }
  }

  Future<void> _resolveAlert(SosAlert alert) async {
    await context.read<SosRepository>().resolveAlert(alert.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('SOS alert resolved.')),
    );
  }

  Color _statusColor(SosStatus status) {
    switch (status) {
      case SosStatus.active:
        return AppTheme.dangerRed;
      case SosStatus.resolved:
        return AppTheme.onTimeGreen;
      case SosStatus.cancelled:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sos = context.watch<SosRepository>();
    final active = sos.activeAlert;
    final history = sos.history;

    return Scaffold(
      appBar: AppBar(title: const Text('SOS — Emergency')),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing),
        children: [
          if (active != null)
            _ActiveAlertCard(
              alert: active,
              timeLabel: _timeLabel(active.triggeredAt),
              elapsedLabel: _elapsedLabel(active.triggeredAt),
              onCancel: () => _cancelAlert(active),
              onResolve: () => _resolveAlert(active),
            )
          else
            SizedBox(
              height: 120,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sending ? null : _openConfirmSheet,
                icon: const Icon(Icons.sos, size: 36),
                label: const Text(
                  'SOS — Emergency',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.dangerRed,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Tap SOS only in a real emergency. The alert is recorded on '
            'this device and shown as a notification here. Sending it to '
            'the university or a parent\'s own phone needs a backend — '
            'roadmap.',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 20),
          Text(
            'Alert history',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No SOS alerts yet.'),
              ),
            )
          else
            for (final alert in history)
              _HistoryRow(
                alert: alert,
                timeLabel: _timeLabel(alert.triggeredAt),
                statusColor: _statusColor(alert.status),
              ),
        ],
      ),
    );
  }
}

class _ActiveAlertCard extends StatelessWidget {
  const _ActiveAlertCard({
    required this.alert,
    required this.timeLabel,
    required this.elapsedLabel,
    required this.onCancel,
    required this.onResolve,
  });

  final SosAlert alert;
  final String timeLabel;
  final String elapsedLabel;
  final VoidCallback onCancel;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.dangerRed,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.white),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'SOS alert active',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  elapsedLabel,
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${alert.reason.label} — ${alert.studentName}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              alert.routeName == null
                  ? 'No route selected • $timeLabel'
                  : '${alert.routeName} • $timeLabel',
              style: const TextStyle(color: Colors.white),
            ),
            if (alert.note != null)
              Text(
                alert.note!,
                style: const TextStyle(color: Colors.white),
              ),
            Text(
              alert.locationLabel,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white),
                    ),
                    child: const Text('Cancel alert'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onResolve,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.dangerRed,
                    ),
                    child: const Text('Resolve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.alert,
    required this.timeLabel,
    required this.statusColor,
  });

  final SosAlert alert;
  final String timeLabel;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(Icons.sos, color: statusColor),
        title: Text(
          '${alert.reason.label} — ${alert.studentName}',
        ),
        subtitle: Text(
          alert.routeName == null
              ? '$timeLabel • ${alert.locationLabel}'
              : '${alert.routeName} • $timeLabel • ${alert.locationLabel}',
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            alert.status.label,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _SosConfirmSheet extends StatefulWidget {
  const _SosConfirmSheet({
    required this.routes,
    required this.sending,
    required this.onSend,
  });

  final List<BusRoute> routes;
  final bool sending;
  final Future<void> Function({
    required SosReason reason,
    String? routeId,
    String? routeName,
    required String studentName,
    String? note,
  }) onSend;

  @override
  State<_SosConfirmSheet> createState() => _SosConfirmSheetState();
}

class _SosConfirmSheetState extends State<_SosConfirmSheet> {
  SosReason _reason = SosReason.other;
  String? _routeId;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? get _selectedRouteName {
    final id = _routeId;
    if (id == null) return null;
    for (final route in widget.routes) {
      if (route.id == id) return route.name;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Raise an SOS alert?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            const Text(
              'This records an emergency alert on this phone. Only send '
              'one in a real emergency.',
            ),
            const SizedBox(height: 16),
            const Text(
              'What is happening?',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in SosReason.values)
                  ChoiceChip(
                    label: Text(reason.label),
                    selected: _reason == reason,
                    onSelected: (_) {
                      setState(() => _reason = reason);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _routeId,
              decoration: const InputDecoration(
                labelText: 'Route (optional)',
                border: OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('No route selected'),
                ),
                for (final route in widget.routes)
                  DropdownMenuItem<String?>(
                    value: route.id,
                    child: Text(route.name),
                  ),
              ],
              onChanged: (value) {
                setState(() => _routeId = value);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Your name (optional)',
                hintText: 'Student',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g. Bus stopped near the main gate',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: widget.sending
                    ? null
                    : () async {
                        await widget.onSend(
                          reason: _reason,
                          routeId: _routeId,
                          routeName: _selectedRouteName,
                          studentName: _nameController.text,
                          note: _noteController.text,
                        );
                      },
                icon: const Icon(Icons.sos),
                label: const Text('Send SOS alert'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.dangerRed,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
