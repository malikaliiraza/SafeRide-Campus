import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../announcements/models/announcement.dart';
import '../../announcements/presentation/post_announcement_sheet.dart';
import '../../branding/data/university_profile_repository.dart';
import '../../branding/presentation/university_branding_screen.dart';
import '../../routes/data/repositories/route_repository.dart';
import '../data/admin_repository.dart';
import '../models/admin_bus.dart';
import '../models/admin_driver.dart';
import '../models/admin_student.dart';
import 'admin_entry_sheet.dart';
import 'admin_reports_screen.dart';

/// Admin dashboard for the transport office: the buses, drivers and
/// students the office has added, plus a read-only overview of the routes.
///
/// The megaphone action in the app bar posts an announcement to the
/// students' feed. All records live on this device only — there is no
/// account or backend.
/// The lists start empty; the office adds its own records with the Add
/// button. Routes shown here are the app's sample routes for now —
/// custom routes are coming soon.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      if (_tabIndex != _tabController.index) {
        setState(() => _tabIndex = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  AdminEntryKind get _currentKind {
    return AdminEntryKind.values[_tabIndex];
  }

  Future<void> _addEntry() async {
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AdminEntrySheet(kind: _currentKind),
    );
    if (result == null || !mounted) return;
    final admin = context.read<AdminRepository>();
    switch (_currentKind) {
      case AdminEntryKind.bus:
        await admin.addBus(result as AdminBus);
      case AdminEntryKind.driver:
        await admin.addDriver(result as AdminDriver);
      case AdminEntryKind.student:
        await admin.addStudent(result as AdminStudent);
    }
  }

  Future<void> _editBus(AdminBus bus) async {
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          AdminEntrySheet(kind: AdminEntryKind.bus, existingBus: bus),
    );
    if (result == null || !mounted) return;
    await context.read<AdminRepository>().updateBus(result as AdminBus);
  }

  Future<void> _editDriver(AdminDriver driver) async {
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AdminEntrySheet(
        kind: AdminEntryKind.driver,
        existingDriver: driver,
      ),
    );
    if (result == null || !mounted) return;
    await context.read<AdminRepository>().updateDriver(result as AdminDriver);
  }

  Future<void> _editStudent(AdminStudent student) async {
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AdminEntrySheet(
        kind: AdminEntryKind.student,
        existingStudent: student,
      ),
    );
    if (result == null || !mounted) return;
    await context.read<AdminRepository>().updateStudent(result as AdminStudent);
  }

  Future<void> _postAnnouncement() async {
    final result = await showModalBottomSheet<Announcement?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const PostAnnouncementSheet(),
    );
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Announcement posted')),
    );
  }

  Future<void> _confirmDelete({
    required String label,
    required Future<void> Function() onDelete,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete $label?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await onDelete();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AdminRepository>();
    final routes = context.watch<RouteRepository>();
    final universityProfile =
        context.watch<UniversityProfileRepository>().profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transport office'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'Reports',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AdminReportsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.campaign),
            tooltip: 'Post announcement',
            onPressed: _postAnnouncement,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          tabs: const [
            Tab(text: 'Buses'),
            Tab(text: 'Drivers'),
            Tab(text: 'Students'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEntry,
        icon: const Icon(Icons.add),
        label: Text(switch (_currentKind) {
          AdminEntryKind.bus => 'Add bus',
          AdminEntryKind.driver => 'Add driver',
          AdminEntryKind.student => 'Add student',
        }),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing),
        children: [
          Row(
            children: [
              _CountCard(label: 'Buses', count: admin.busCount),
              const SizedBox(width: 8),
              _CountCard(label: 'Drivers', count: admin.driverCount),
              const SizedBox(width: 8),
              _CountCard(label: 'Students', count: admin.studentCount),
              const SizedBox(width: 8),
              _CountCard(label: 'Routes', count: routes.routes.length),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: universityProfile.brandColor,
                child: Text(
                  universityProfile.monogram,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(universityProfile.name),
              subtitle: Text(
                '${universityProfile.tagline} — Tap to edit branding',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const UniversityBrandingScreen(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Records stay on this device'),
              subtitle: Text('No account or backend yet — multi-device sync is coming soon.'),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: _tabContentHeight(admin),
            child: TabBarView(
              controller: _tabController,
              children: [
                _busList(admin),
                _driverList(admin),
                _studentList(admin),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Routes', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Routes are the app\'s sample routes for now — custom routes are coming soon.',
          ),
          const SizedBox(height: 8),
          for (final route in routes.routes)
            Card(
              child: ListTile(
                leading: const Icon(Icons.route),
                title: Text(route.name),
                subtitle: Text(
                  '${admin.studentsOnRoute(route.id).length} student(s) • Departs ${route.departureLabel}',
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Height for the tab area: tall enough for a few entries, so the
  /// routes section below stays reachable by scrolling.
  double _tabContentHeight(AdminRepository admin) {
    final longest = <int>[
      admin.busCount,
      admin.driverCount,
      admin.studentCount,
    ].reduce((a, b) => a > b ? a : b);
    return 96.0 + longest * 76.0;
  }

  Widget _emptyState(String text) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(text),
      ),
    );
  }

  Widget _busList(AdminRepository admin) {
    if (admin.buses.isEmpty) {
      return _emptyState(
        'No buses yet — the transport office adds them with the Add button.',
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: admin.buses.length,
      itemBuilder: (context, index) {
        final bus = admin.buses[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.directions_bus),
            title: Text(bus.plateNumber),
            subtitle: Text(
              'Capacity ${bus.capacity} • ${bus.routeName ?? 'No route'}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusChip(
                  label: bus.statusLabel,
                  color: bus.isActive
                      ? AppTheme.onTimeGreen
                      : AppTheme.alertAmber,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete ${bus.plateNumber}',
                  onPressed: () => _confirmDelete(
                    label: bus.plateNumber,
                    onDelete: () => admin.removeBus(bus.id),
                  ),
                ),
              ],
            ),
            onTap: () => _editBus(bus),
          ),
        );
      },
    );
  }

  Widget _driverList(AdminRepository admin) {
    if (admin.drivers.isEmpty) {
      return _emptyState(
        'No drivers yet — the transport office adds them with the Add button.',
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: admin.drivers.length,
      itemBuilder: (context, index) {
        final driver = admin.drivers[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.person),
            title: Text(driver.name),
            subtitle: Text(
              'Licence ${driver.licenceNo} • ${driver.assignedBusPlate ?? 'No bus'}',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete ${driver.name}',
              onPressed: () => _confirmDelete(
                label: driver.name,
                onDelete: () => admin.removeDriver(driver.id),
              ),
            ),
            onTap: () => _editDriver(driver),
          ),
        );
      },
    );
  }

  Widget _studentList(AdminRepository admin) {
    if (admin.students.isEmpty) {
      return _emptyState(
        'No students yet — the transport office adds them with the Add button.',
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: admin.students.length,
      itemBuilder: (context, index) {
        final student = admin.students[index];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.school),
            title: Text(student.name),
            subtitle: Text('${student.studentId} • ${student.routeName}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusChip(
                  label: student.feeLabel,
                  color: student.feePaid
                      ? AppTheme.onTimeGreen
                      : AppTheme.alertAmber,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete ${student.name}',
                  onPressed: () => _confirmDelete(
                    label: student.name,
                    onDelete: () => admin.removeStudent(student.id),
                  ),
                ),
              ],
            ),
            onTap: () => _editStudent(student),
          ),
        );
      },
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Column(
            children: [
              Text(
                '$count',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Text(label, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
