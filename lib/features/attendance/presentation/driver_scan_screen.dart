import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../admin/data/admin_repository.dart';
import '../../admin/models/admin_student.dart';
import '../../routes/data/models/bus_route.dart';
import '../data/attendance_repository.dart';
import '../models/boarding_record.dart';

/// Matches a scanned code against the students recorded on this device.
///
/// A code matches a student when it equals their student ID (e.g. the CMS
/// number) or, when the transport office recorded one, their digital-pass
/// serial (e.g. "SRP-483920") — the pass QR encodes exactly that serial.
/// Comparison ignores surrounding whitespace and case, so a scan and a
/// hand-typed code behave the same. Returns null when nothing matches.
AdminStudent? findStudentForCode(List<AdminStudent> students, String code) {
  final trimmed = code.trim().toLowerCase();
  if (trimmed.isEmpty) return null;
  for (final student in students) {
    if (student.studentId.trim().toLowerCase() == trimmed) return student;
    if (student.passSerial.isNotEmpty &&
        student.passSerial.trim().toLowerCase() == trimmed) {
      return student;
    }
  }
  return null;
}

/// What one scan attempt found.
enum DriverScanOutcome { boarded, alreadyBoarded, wrongRoute, unknown }

/// Driver mode: scan a student's QR code and mark them boarded.
///
/// The camera reads the code; if the camera is unavailable (no permission,
/// web without a camera) the code can be typed in by hand. The code is
/// matched against the students the transport office recorded on this
/// device — their student ID, or their digital-pass serial when the office
/// recorded one. A code that matches nothing marks nobody: the driver
/// marks that student manually from the list instead. Boarding is recorded
/// on this device only.
class DriverScanScreen extends StatefulWidget {
  const DriverScanScreen({required this.route, super.key});

  final BusRoute route;

  @override
  State<DriverScanScreen> createState() => _DriverScanScreenState();
}

class _DriverScanScreenState extends State<DriverScanScreen> {
  final TextEditingController _manualController = TextEditingController();

  String? _lastCode;
  AdminStudent? _matched;
  DriverScanOutcome? _outcome;
  BoardingRecord? _record;
  bool _checking = false;

  Future<void> _checkCode(String code) async {
    if (_checking || code.trim().isEmpty || code == _lastCode) return;
    setState(() {
      _checking = true;
      _lastCode = code;
    });
    final admin = context.read<AdminRepository>();
    final attendance = context.read<AttendanceRepository>();
    final now = DateTime.now();
    final onRoute =
        findStudentForCode(admin.studentsOnRoute(widget.route.id), code);
    AdminStudent? matched;
    DriverScanOutcome outcome;
    BoardingRecord? record;
    if (onRoute != null) {
      matched = onRoute;
      final existing = attendance.recordFor(
        onRoute.studentId,
        widget.route.id,
        now,
      );
      if (existing != null) {
        outcome = DriverScanOutcome.alreadyBoarded;
        record = existing;
      } else {
        record = await attendance.markBoarded(
          BoardingRecord(
            id: attendance.nextId(),
            studentId: onRoute.studentId,
            studentName: onRoute.name,
            routeId: widget.route.id,
            boardedAt: now,
            method: 'scan',
          ),
        );
        outcome = DriverScanOutcome.boarded;
      }
    } else {
      // The code may belong to a student on another route — say so
      // honestly instead of calling it unknown.
      final elsewhere = findStudentForCode(admin.students, code);
      if (elsewhere != null) {
        matched = elsewhere;
        outcome = DriverScanOutcome.wrongRoute;
      } else {
        outcome = DriverScanOutcome.unknown;
      }
    }
    if (!mounted) return;
    setState(() {
      _matched = matched;
      _outcome = outcome;
      _record = record;
      _checking = false;
    });
  }

  void _scanAnother() {
    setState(() {
      _lastCode = null;
      _matched = null;
      _outcome = null;
      _record = null;
      _manualController.clear();
    });
  }

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  Color _resultColor() {
    return switch (_outcome) {
      DriverScanOutcome.boarded => AppTheme.onTimeGreen,
      DriverScanOutcome.alreadyBoarded => AppTheme.alertAmber,
      DriverScanOutcome.wrongRoute => AppTheme.alertAmber,
      DriverScanOutcome.unknown => AppTheme.dangerRed,
      null => AppTheme.primaryTeal,
    };
  }

  String _timeLabel(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _resultText() {
    final name = _matched?.name ?? '';
    return switch (_outcome) {
      DriverScanOutcome.boarded =>
        '$name boarded at ${_record == null ? '' : _timeLabel(_record!.boardedAt)}.',
      DriverScanOutcome.alreadyBoarded =>
        '$name already boarded today'
        '${_record == null ? '.' : ' at ${_timeLabel(_record!.boardedAt)}.'}',
      DriverScanOutcome.wrongRoute =>
        '$name is on ${_matched?.routeName ?? 'another route'}, not ${widget.route.name} — check the route and scan again.',
      DriverScanOutcome.unknown =>
        'Not recognised — mark the student manually from the list.',
      null => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Scan boarding — ${widget.route.name}')),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: SizedBox(
              height: 280,
              child: MobileScanner(
                onDetect: (capture) {
                  final code = capture.barcodes.firstOrNull?.rawValue;
                  if (code != null) _checkCode(code);
                },
                errorBuilder: (context, error) {
                  return const ColoredBox(
                    color: Colors.black12,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Camera unavailable — enter the student ID or '
                          'pass serial below instead.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Point the camera at the student\'s pass QR code, or type their student ID or pass serial:',
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualController,
                  decoration: const InputDecoration(
                    labelText: 'Student ID or pass serial',
                    hintText: 'F24-BSSE-0068 or SRP-483920',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _checking
                    ? null
                    : () => _checkCode(_manualController.text),
                child: const Text('Check'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_checking) const Center(child: CircularProgressIndicator()),
          if (_outcome != null && !_checking)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _lastCode ?? '',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _resultText(),
                      style: TextStyle(
                        color: _resultColor(),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _scanAnother,
                      child: const Text('Scan another'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
