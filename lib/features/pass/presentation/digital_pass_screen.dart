import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/app_theme.dart';
import '../../branding/data/university_profile_repository.dart';
import '../../routes/data/models/bus_route.dart';
import '../../routes/data/repositories/route_repository.dart';
import '../data/bus_pass_repository.dart';
import '../models/bus_pass.dart';
import 'fee_payment_screen.dart';

/// The student's digital bus pass: setup form when there is no pass yet,
/// then a pass card with a QR code of the pass serial.
///
/// The pass is stored only on this phone. The fee amount starts at the
/// sample fee and the student edits it to what their university charges —
/// the screen says so, because no real university fee is bundled.
class DigitalPassScreen extends StatefulWidget {
  const DigitalPassScreen({super.key});

  @override
  State<DigitalPassScreen> createState() => _DigitalPassScreenState();
}

class _DigitalPassScreenState extends State<DigitalPassScreen> {
  final BusPassRepository _repository = const BusPassRepository();
  BusPass? _pass;
  bool _loading = true;

  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _semesterController = TextEditingController(
    text: BusPass.defaultSemesterLabel(DateTime.now()),
  );
  final _feeController = TextEditingController(
    text: BusPass.sampleFeePkr.toString(),
  );
  String? _selectedRouteId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPass();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _semesterController.dispose();
    _feeController.dispose();
    super.dispose();
  }

  Future<void> _loadPass() async {
    final pass = await _repository.loadPass();
    if (mounted) {
      setState(() {
        _pass = pass;
        _loading = false;
      });
    }
  }

  Future<void> _createPass() async {
    final name = _nameController.text.trim();
    final studentId = _idController.text.trim();
    final semester = _semesterController.text.trim();
    final fee = int.tryParse(_feeController.text.trim());
    final routes = context.read<RouteRepository>().routes;
    final route = routes.where((r) => r.id == _selectedRouteId).firstOrNull;
    if (name.isEmpty || studentId.isEmpty || semester.isEmpty) {
      setState(() => _error = 'Fill in your name, student ID and semester.');
      return;
    }
    if (fee == null || fee <= 0) {
      setState(() => _error = 'Enter the semester fee in rupees.');
      return;
    }
    if (route == null) {
      setState(() => _error = 'Pick your bus route.');
      return;
    }
    final pass = BusPass(
      serial: _repository.nextSerial(),
      studentName: name,
      studentId: studentId,
      routeId: route.id,
      routeName: route.name,
      semesterLabel: semester,
      feeAmountPkr: fee,
    );
    await _repository.savePass(pass);
    setState(() {
      _pass = pass;
      _error = null;
    });
  }

  Future<void> _openPayment() async {
    final pass = _pass;
    if (pass == null) return;
    final paid = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FeePaymentScreen(pass: pass),
      ),
    );
    if (paid == true) await _loadPass();
  }

  Future<void> _removePass() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove bus pass?'),
        content: const Text(
          'This deletes the pass and its fee record from this phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _repository.clearPass();
    if (!mounted) return;
    setState(() => _pass = null);
  }

  Color _statusColor(BusPass pass) {
    if (pass.isActive) return AppTheme.onTimeGreen;
    if (pass.isExpired) return AppTheme.dangerRed;
    return AppTheme.alertAmber;
  }

  @override
  Widget build(BuildContext context) {
    final routes = context.watch<RouteRepository>().routes;
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('My bus pass')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final pass = _pass;
    return Scaffold(
      appBar: AppBar(title: const Text('My bus pass')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: pass == null
            ? _SetupForm(
                nameController: _nameController,
                idController: _idController,
                semesterController: _semesterController,
                feeController: _feeController,
                routes: routes,
                selectedRouteId: _selectedRouteId,
                onRouteChanged: (value) {
                  setState(() => _selectedRouteId = value);
                },
                error: _error,
                onCreate: _createPass,
              )
            : _PassCard(
                pass: pass,
                statusColor: _statusColor(pass),
                onPayFee: _openPayment,
                onRemove: _removePass,
              ),
      ),
    );
  }
}

class _SetupForm extends StatelessWidget {
  const _SetupForm({
    required this.nameController,
    required this.idController,
    required this.semesterController,
    required this.feeController,
    required this.routes,
    required this.selectedRouteId,
    required this.onRouteChanged,
    required this.error,
    required this.onCreate,
  });

  final TextEditingController nameController;
  final TextEditingController idController;
  final TextEditingController semesterController;
  final TextEditingController feeController;
  final List<BusRoute> routes;
  final String? selectedRouteId;
  final ValueChanged<String?> onRouteChanged;
  final String? error;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Set up your semester bus pass. It lives only on this phone — '
          'no account needed.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Full name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: idController,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: 'Student ID (e.g. CMS number)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: selectedRouteId,
          decoration: const InputDecoration(
            labelText: 'Bus route',
            border: OutlineInputBorder(),
          ),
          items: routes
              .map(
                (route) => DropdownMenuItem<String>(
                  value: route.id,
                  child: Text('${route.name} — ${route.from} to ${route.to}'),
                ),
              )
              .toList(),
          onChanged: onRouteChanged,
        ),
        const SizedBox(height: 12),
        TextField(
          controller: semesterController,
          decoration: const InputDecoration(
            labelText: 'Semester (e.g. Fall 2026)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: feeController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Semester fee (Rs.)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'The fee starts at a sample Rs. 12,000 — change it to the fee '
          'your university charges. No real university fee is bundled.',
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: const TextStyle(color: AppTheme.dangerRed)),
        ],
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: onCreate,
          child: const Text('Create my bus pass'),
        ),
      ],
    );
  }
}

class _PassCard extends StatelessWidget {
  const _PassCard({
    required this.pass,
    required this.statusColor,
    required this.onPayFee,
    required this.onRemove,
  });

  final BusPass pass;
  final Color statusColor;
  final VoidCallback onPayFee;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final universityProfile =
        context.watch<UniversityProfileRepository>().profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(
                  universityProfile.name,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                QrImageView(
                  data: pass.serial,
                  version: QrVersions.auto,
                  size: 220,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 16),
                Text(
                  pass.serial,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    pass.statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Show this code to the conductor. It works offline.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _PassRow(label: 'Student', value: pass.studentName),
        _PassRow(label: 'Student ID', value: pass.studentId),
        _PassRow(label: 'Route', value: pass.routeName),
        _PassRow(label: 'Semester', value: pass.semesterLabel),
        _PassRow(
          label: 'Semester fee',
          value: 'Rs. ${pass.feeAmountPkr}',
        ),
        _PassRow(
          label: 'Fee',
          value: pass.feePaid
              ? 'Paid via ${pass.paidVia ?? '—'} on ${pass.paidAtLabel}'
              : 'Unpaid',
        ),
        _PassRow(label: 'Valid', value: pass.validRangeLabel),
        if (pass.isActive)
          _PassRow(
            label: 'Days left',
            value: '${pass.daysLeft}',
          ),
        const SizedBox(height: 24),
        if (!pass.isActive)
          ElevatedButton(
            onPressed: onPayFee,
            child: Text(
              pass.isExpired ? 'Renew — pay semester fee' : 'Pay semester fee',
            ),
          ),
        if (!pass.isActive) const SizedBox(height: 12),
        TextButton(onPressed: onRemove, child: const Text('Remove pass')),
      ],
    );
  }
}

class _PassRow extends StatelessWidget {
  const _PassRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
