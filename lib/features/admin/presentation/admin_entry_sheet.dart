import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../routes/data/models/bus_route.dart';
import '../../routes/data/repositories/route_repository.dart';
import '../data/admin_repository.dart';
import '../models/admin_bus.dart';
import '../models/admin_driver.dart';
import '../models/admin_student.dart';

/// Which kind of record the admin entry sheet is adding or editing.
enum AdminEntryKind { bus, driver, student }

/// Bottom-sheet form for adding or editing one admin record.
///
/// Pops with the created or updated [AdminBus], [AdminDriver] or
/// [AdminStudent] on save, or null when the sheet is dismissed. Required
/// fields are validated; invalid input shows the field errors and a
/// SnackBar, and nothing is saved.
class AdminEntrySheet extends StatefulWidget {
  const AdminEntrySheet({
    required this.kind,
    this.existingBus,
    this.existingDriver,
    this.existingStudent,
    super.key,
  });

  final AdminEntryKind kind;
  final AdminBus? existingBus;
  final AdminDriver? existingDriver;
  final AdminStudent? existingStudent;

  bool get isEditing {
    return existingBus != null ||
        existingDriver != null ||
        existingStudent != null;
  }

  @override
  State<AdminEntrySheet> createState() => _AdminEntrySheetState();
}

class _AdminEntrySheetState extends State<AdminEntrySheet> {
  final _formKey = GlobalKey<FormState>();
  final _firstController = TextEditingController();
  final _secondController = TextEditingController();
  final _thirdController = TextEditingController();
  final _fourthController = TextEditingController();

  String? _selectedRouteId;
  String? _selectedBusId;
  bool _isActive = true;
  bool _feePaid = false;

  @override
  void initState() {
    super.initState();
    switch (widget.kind) {
      case AdminEntryKind.bus:
        final bus = widget.existingBus;
        _firstController.text = bus?.plateNumber ?? '';
        _secondController.text = bus?.capacity.toString() ?? '';
        _selectedRouteId = bus?.routeId;
        _isActive = bus?.isActive ?? true;
      case AdminEntryKind.driver:
        final driver = widget.existingDriver;
        _firstController.text = driver?.name ?? '';
        _secondController.text = driver?.phone ?? '';
        _thirdController.text = driver?.licenceNo ?? '';
        _selectedBusId = driver?.assignedBusId;
      case AdminEntryKind.student:
        final student = widget.existingStudent;
        _firstController.text = student?.name ?? '';
        _secondController.text = student?.studentId ?? '';
        _thirdController.text = student?.phone ?? '';
        _fourthController.text = student?.passSerial ?? '';
        _selectedRouteId = student?.routeId;
        _feePaid = student?.feePaid ?? false;
    }
    // A new student needs a route; default to the first one so the form
    // is ready to save. Existing students already carry theirs.
    if (widget.kind == AdminEntryKind.student && _selectedRouteId == null) {
      final routes = context.read<RouteRepository>().routes;
      if (routes.isNotEmpty) _selectedRouteId = routes.first.id;
    }
  }

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    _thirdController.dispose();
    _fourthController.dispose();
    super.dispose();
  }

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  String? _capacityValidator(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) return 'Capacity must be a number';
    if (parsed <= 0) return 'Capacity must be more than 0';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fix the highlighted fields.'),
        ),
      );
      return;
    }
    final admin = context.read<AdminRepository>();
    switch (widget.kind) {
      case AdminEntryKind.bus:
        final route = _selectedRouteId == null
            ? null
            : context
                .read<RouteRepository>()
                .routes
                .firstWhere((r) => r.id == _selectedRouteId);
        Navigator.of(context).pop(
          AdminBus(
            id: widget.existingBus?.id ?? admin.nextId('BUS'),
            plateNumber: _firstController.text.trim(),
            capacity: int.parse(_secondController.text.trim()),
            routeId: route?.id,
            routeName: route?.name,
            isActive: _isActive,
          ),
        );
      case AdminEntryKind.driver:
        final bus = _selectedBusId == null
            ? null
            : admin.buses.firstWhere((b) => b.id == _selectedBusId);
        Navigator.of(context).pop(
          AdminDriver(
            id: widget.existingDriver?.id ?? admin.nextId('DRV'),
            name: _firstController.text.trim(),
            phone: _secondController.text.trim(),
            licenceNo: _thirdController.text.trim(),
            assignedBusId: bus?.id,
            assignedBusPlate: bus?.plateNumber,
          ),
        );
      case AdminEntryKind.student:
        if (_selectedRouteId == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please pick a route.')),
          );
          return;
        }
        final route = context
            .read<RouteRepository>()
            .routes
            .firstWhere((r) => r.id == _selectedRouteId);
        Navigator.of(context).pop(
          AdminStudent(
            id: widget.existingStudent?.id ?? admin.nextId('STU'),
            name: _firstController.text.trim(),
            studentId: _secondController.text.trim(),
            routeId: route.id,
            routeName: route.name,
            phone: _thirdController.text.trim(),
            feePaid: _feePaid,
            passSerial: _fourthController.text.trim(),
          ),
        );
    }
  }

  String get _title {
    final action = widget.isEditing ? 'Edit' : 'Add';
    switch (widget.kind) {
      case AdminEntryKind.bus:
        return '$action bus';
      case AdminEntryKind.driver:
        return '$action driver';
      case AdminEntryKind.student:
        return '$action student';
    }
  }

  @override
  Widget build(BuildContext context) {
    final routes = context.watch<RouteRepository>().routes;
    final buses = context.watch<AdminRepository>().buses;

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              ..._fields(routes, buses),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _save,
                child: Text(widget.isEditing ? 'Save changes' : 'Add'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _fields(
    List<BusRoute> routes,
    List<AdminBus> buses,
  ) {
    switch (widget.kind) {
      case AdminEntryKind.bus:
        return <Widget>[
          TextFormField(
            controller: _firstController,
            decoration: const InputDecoration(labelText: 'Plate number'),
            textCapitalization: TextCapitalization.characters,
            validator: (value) => _requiredValidator(value, 'Plate number'),
          ),
          TextFormField(
            controller: _secondController,
            decoration: const InputDecoration(labelText: 'Capacity (seats)'),
            keyboardType: TextInputType.number,
            validator: _capacityValidator,
          ),
          DropdownButtonFormField<String?>(
            initialValue: _selectedRouteId,
            decoration: const InputDecoration(labelText: 'Route'),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('No route'),
              ),
              for (final route in routes)
                DropdownMenuItem<String?>(
                  value: route.id,
                  child: Text(route.name),
                ),
            ],
            onChanged: (value) {
              setState(() => _selectedRouteId = value);
            },
          ),
          SwitchListTile(
            title: const Text('Active'),
            subtitle: const Text('Inactive buses stay listed but are out of service.'),
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
          ),
        ];
      case AdminEntryKind.driver:
        return <Widget>[
          TextFormField(
            controller: _firstController,
            decoration: const InputDecoration(labelText: 'Full name'),
            textCapitalization: TextCapitalization.words,
            validator: (value) => _requiredValidator(value, 'Name'),
          ),
          TextFormField(
            controller: _secondController,
            decoration: const InputDecoration(labelText: 'Phone'),
            keyboardType: TextInputType.phone,
          ),
          TextFormField(
            controller: _thirdController,
            decoration: const InputDecoration(labelText: 'Licence number'),
            validator: (value) => _requiredValidator(value, 'Licence number'),
          ),
          DropdownButtonFormField<String?>(
            initialValue: _selectedBusId,
            decoration: const InputDecoration(labelText: 'Assigned bus'),
            items: <DropdownMenuItem<String?>>[
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('No bus'),
              ),
              for (final bus in buses)
                DropdownMenuItem<String?>(
                  value: bus.id,
                  child: Text(bus.plateNumber),
                ),
            ],
            onChanged: (value) {
              setState(() => _selectedBusId = value);
            },
          ),
        ];
      case AdminEntryKind.student:
        return <Widget>[
          TextFormField(
            controller: _firstController,
            decoration: const InputDecoration(labelText: 'Full name'),
            textCapitalization: TextCapitalization.words,
            validator: (value) => _requiredValidator(value, 'Name'),
          ),
          TextFormField(
            controller: _secondController,
            decoration:
                const InputDecoration(labelText: 'Student ID (e.g. CMS number)'),
            validator: (value) => _requiredValidator(value, 'Student ID'),
          ),
          TextFormField(
            controller: _thirdController,
            decoration: const InputDecoration(labelText: 'Phone'),
            keyboardType: TextInputType.phone,
          ),
          TextFormField(
            controller: _fourthController,
            decoration: const InputDecoration(
              labelText: 'Pass serial (optional)',
              hintText: 'SRP-483920 — from the student\'s digital bus pass',
            ),
            textCapitalization: TextCapitalization.characters,
          ),
          DropdownButtonFormField<String?>(
            initialValue: _selectedRouteId,
            decoration: const InputDecoration(labelText: 'Route'),
            items: <DropdownMenuItem<String?>>[
              for (final route in routes)
                DropdownMenuItem<String?>(
                  value: route.id,
                  child: Text(route.name),
                ),
            ],
            onChanged: (value) {
              setState(() => _selectedRouteId = value);
            },
          ),
          SwitchListTile(
            title: const Text('Semester fee paid'),
            subtitle: const Text('Mark paid only after the office has confirmed the payment.'),
            value: _feePaid,
            onChanged: (value) => setState(() => _feePaid = value),
          ),
        ];
    }
  }
}
