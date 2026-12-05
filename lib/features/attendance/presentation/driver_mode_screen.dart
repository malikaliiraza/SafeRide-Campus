import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../admin/data/admin_repository.dart';
import '../../admin/models/admin_student.dart';
import '../../routes/data/models/bus_route.dart';
import '../../routes/data/repositories/route_repository.dart';
import '../data/attendance_repository.dart';
import '../models/boarding_record.dart';
import 'driver_scan_screen.dart';

/// Driver mode: mark the students boarding this route today.
///
/// The driver picks a route, sees the students the transport office
/// recorded for it, and taps a row — or scans the student's pass QR — to
/// mark them boarded. A boarded row shows a green check and the boarding
/// time; tapping it again asks before removing the record, so a mistaken
/// tap can be undone. When the office has recorded no students for the
/// route, the screen says so honestly instead of inventing a list.
///
/// Attendance is recorded on this device only. There is no driver login
/// yet — anyone holding the phone can open this screen — and no sync to
/// another phone; both are roadmap.
class DriverModeScreen extends StatefulWidget {
  const DriverModeScreen({super.key});

  @override
  State<DriverModeScreen> createState() => _DriverModeScreenState();
}

class _DriverModeScreenState extends State<DriverModeScreen> {
  String? _selectedRouteId;

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _todayLabel() {
    final now = DateTime.now();
    return '${_weekdays[now.weekday - 1]}, ${now.day} '
        '${_months[now.month - 1]} ${now.year}';
  }

  String _timeLabel(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _toggleBoarded(
    AdminStudent student,
    BusRoute route,
    BoardingRecord? existing,
  ) async {
    final attendance = context.read<AttendanceRepository>();
    if (existing != null) {
      final remove = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Remove boarding?'),
          content: Text(
            '${student.name} was marked boarded at '
            '${_timeLabel(existing.boardedAt)}. Remove the record?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (remove == true) {
        await attendance.unmarkBoarded(
          student.studentId,
          route.id,
          DateTime.now(),
        );
      }
      return;
    }
    await attendance.markBoarded(
      BoardingRecord(
        id: attendance.nextId(),
        studentId: student.studentId,
        studentName: student.name,
        routeId: route.id,
        boardedAt: DateTime.now(),
        method: 'manual',
      ),
    );
  }

  void _openScanner(BusRoute route) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DriverScanScreen(route: route),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final routes = context.watch<RouteRepository>().routes;
    final admin = context.watch<AdminRepository>();
    final attendance = context.watch<AttendanceRepository>();
    final today = DateTime.now();

    // Default to the first route; the driver can switch with the picker.
    final selectedRoute = _selectedRouteId == null
        ? (routes.isEmpty ? null : routes.first)
        : routes.firstWhere(
            (route) => route.id == _selectedRouteId,
            orElse: () => routes.first,
          );
    final students = selectedRoute == null
        ? <AdminStudent>[]
        : admin.studentsOnRoute(selectedRoute.id);
    final boardedIds = selectedRoute == null
        ? <String>{}
        : attendance.boardedStudentIds(selectedRoute.id, today);
    final boardedCount = selectedRoute == null
        ? 0
        : attendance.boardedCount(selectedRoute.id, today);

    return Scaffold(
      appBar: AppBar(title: const Text('Driver mode')),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _todayLabel(),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedRoute == null
                        ? 'No routes available.'
                        : '$boardedCount of ${students.length} boarded',
                    style: TextStyle(
                      color: boardedCount == students.length &&
                              students.isNotEmpty
                          ? AppTheme.onTimeGreen
                          : null,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: selectedRoute?.id,
            decoration: const InputDecoration(
              labelText: 'Route',
              border: OutlineInputBorder(),
            ),
            items: <DropdownMenuItem<String>>[
              for (final route in routes)
                DropdownMenuItem<String>(
                  value: route.id,
                  child: Text(route.name),
                ),
            ],
            onChanged: (value) {
              setState(() => _selectedRouteId = value);
            },
          ),
          const SizedBox(height: 12),
          if (selectedRoute != null)
            ElevatedButton.icon(
              onPressed: () => _openScanner(selectedRoute),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan pass QR'),
            ),
          const SizedBox(height: 16),
          if (selectedRoute == null)
            const Text('No routes available.')
          else if (students.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No students recorded for ${selectedRoute.name} yet. '
                  'Add students in the Transport office dashboard first — '
                  'this list only shows students the office has recorded.',
                ),
              ),
            )
          else
            for (final student in students)
              _StudentRow(
                student: student,
                record: attendance.recordFor(
                  student.studentId,
                  selectedRoute.id,
                  today,
                ),
                isBoarded: boardedIds.contains(student.studentId),
                timeLabel: _timeLabel,
                onTap: () async {
                  await _toggleBoarded(
                    student,
                    selectedRoute,
                    attendance.recordFor(
                      student.studentId,
                      selectedRoute.id,
                      today,
                    ),
                  );
                },
              ),
          const SizedBox(height: 16),
          const Text(
            'Attendance is recorded on this device only.',
            style: TextStyle(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({
    required this.student,
    required this.record,
    required this.isBoarded,
    required this.timeLabel,
    required this.onTap,
  });

  final AdminStudent student;
  final BoardingRecord? record;
  final bool isBoarded;
  final String Function(DateTime date) timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final boardedRecord = record;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          isBoarded ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isBoarded ? AppTheme.onTimeGreen : null,
        ),
        title: Text(student.name),
        subtitle: Text('${student.studentId} • ${student.feeLabel}'),
        trailing: isBoarded && boardedRecord != null
            ? Text(
                'Boarded ${timeLabel(boardedRecord.boardedAt)}',
                style: const TextStyle(
                  color: AppTheme.onTimeGreen,
                  fontWeight: FontWeight.w600,
                ),
              )
            : const Text('Board'),
        onTap: onTap,
      ),
    );
  }
}
