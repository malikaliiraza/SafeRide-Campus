import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'features/admin/data/admin_repository.dart';
import 'features/alerts/domain/parent_alert_service.dart';
import 'features/attendance/data/attendance_repository.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/routes/data/repositories/route_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ParentAlertService.initNotifications();
  final repository = RouteRepository();
  await repository.loadRecordedHistory();
  final adminRepository = AdminRepository();
  await adminRepository.load();
  final attendanceRepository = AttendanceRepository();
  await attendanceRepository.load();
  runApp(
    SafeRideCampusApp(
      repository: repository,
      adminRepository: adminRepository,
      attendanceRepository: attendanceRepository,
    ),
  );
}

/// SafeRide Campus v0.5.0 — entry point.
///
/// The app runs fully offline on the device: no backend, account, or API
/// key is needed. [RouteRepository] holds the routes (sample data, clearly
/// marked); trips recorded on this device replace the sample delays, live
/// GPS tracking runs on the trip screen, tickets are issued and validated
/// on the phone, and parent alerts fire as local notifications. The
/// transport office's buses, drivers and students live in
/// [AdminRepository] and are managed from the admin dashboard, and the
/// driver's boarding attendance for each route lives in
/// [AttendanceRepository] and is marked from driver mode.
class SafeRideCampusApp extends StatelessWidget {
  const SafeRideCampusApp({
    required this.repository,
    required this.adminRepository,
    this.attendanceRepository,
    super.key,
  });

  final RouteRepository repository;
  final AdminRepository adminRepository;

  /// Attendance store; created here when a test or embedder does not pass
  /// one, so the home screen's boarded-today count always has a provider.
  final AttendanceRepository? attendanceRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<RouteRepository>.value(value: repository),
        ChangeNotifierProvider<AdminRepository>.value(value: adminRepository),
        ChangeNotifierProvider<AttendanceRepository>.value(
          value: attendanceRepository ?? AttendanceRepository(),
        ),
      ],
      child: MaterialApp(
        title: 'SafeRide Campus',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const HomeScreen(),
      ),
    );
  }
}
