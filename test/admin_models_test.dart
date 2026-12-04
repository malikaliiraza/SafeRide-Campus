import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/admin/models/admin_bus.dart';
import 'package:saferide_campus/features/admin/models/admin_driver.dart';
import 'package:saferide_campus/features/admin/models/admin_student.dart';

void main() {
  group('AdminBus', () {
    const bus = AdminBus(
      id: 'BUS-483920',
      plateNumber: 'LEA-24-1234',
      capacity: 40,
      routeId: 'route-a',
      routeName: 'Route A',
    );

    test('JSON round-trip keeps every field', () {
      final decoded = AdminBus.fromJson(
        jsonDecode(jsonEncode(bus.toJson())) as Map<String, dynamic>,
      );
      expect(decoded.id, 'BUS-483920');
      expect(decoded.plateNumber, 'LEA-24-1234');
      expect(decoded.capacity, 40);
      expect(decoded.routeId, 'route-a');
      expect(decoded.routeName, 'Route A');
      expect(decoded.isActive, isTrue);
    });

    test('isActive defaults to true', () {
      expect(bus.isActive, isTrue);
      expect(bus.statusLabel, 'Active');
    });

    test('copyWith replaces only the given fields', () {
      final updated = bus.copyWith(capacity: 30, isActive: false);
      expect(updated.capacity, 30);
      expect(updated.isActive, isFalse);
      expect(updated.statusLabel, 'Inactive');
      expect(updated.plateNumber, 'LEA-24-1234');
    });

    test('a bus with no route round-trips', () {
      const unassigned = AdminBus(
        id: 'BUS-000001',
        plateNumber: 'LEA-24-9999',
        capacity: 25,
      );
      final decoded = AdminBus.fromJson(
        jsonDecode(jsonEncode(unassigned.toJson())) as Map<String, dynamic>,
      );
      expect(decoded.routeId, isNull);
      expect(decoded.routeName, isNull);
    });
  });

  group('AdminDriver', () {
    const driver = AdminDriver(
      id: 'DRV-483920',
      name: 'Ahmed Khan',
      phone: '03001234567',
      licenceNo: 'LIC-12345',
      assignedBusId: 'BUS-483920',
      assignedBusPlate: 'LEA-24-1234',
    );

    test('JSON round-trip keeps every field', () {
      final decoded = AdminDriver.fromJson(
        jsonDecode(jsonEncode(driver.toJson())) as Map<String, dynamic>,
      );
      expect(decoded.id, 'DRV-483920');
      expect(decoded.name, 'Ahmed Khan');
      expect(decoded.phone, '03001234567');
      expect(decoded.licenceNo, 'LIC-12345');
      expect(decoded.assignedBusId, 'BUS-483920');
      expect(decoded.assignedBusPlate, 'LEA-24-1234');
    });

    test('copyWith replaces only the given fields', () {
      final updated = driver.copyWith(name: 'Bilal Ahmed');
      expect(updated.name, 'Bilal Ahmed');
      expect(updated.licenceNo, 'LIC-12345');
      expect(updated.assignedBusId, 'BUS-483920');
    });

    test('a driver with no bus round-trips', () {
      const unassigned = AdminDriver(
        id: 'DRV-000001',
        name: 'Usman Ali',
        phone: '03007654321',
        licenceNo: 'LIC-99999',
      );
      final decoded = AdminDriver.fromJson(
        jsonDecode(jsonEncode(unassigned.toJson())) as Map<String, dynamic>,
      );
      expect(decoded.assignedBusId, isNull);
      expect(decoded.assignedBusPlate, isNull);
    });
  });

  group('AdminStudent', () {
    const student = AdminStudent(
      id: 'STU-483920',
      name: 'Ali Raza',
      studentId: 'F24-BSSE-0068',
      routeId: 'route-a',
      routeName: 'Route A',
      phone: '03001234567',
    );

    test('JSON round-trip keeps every field', () {
      final decoded = AdminStudent.fromJson(
        jsonDecode(jsonEncode(student.toJson())) as Map<String, dynamic>,
      );
      expect(decoded.id, 'STU-483920');
      expect(decoded.name, 'Ali Raza');
      expect(decoded.studentId, 'F24-BSSE-0068');
      expect(decoded.routeId, 'route-a');
      expect(decoded.routeName, 'Route A');
      expect(decoded.phone, '03001234567');
      expect(decoded.feePaid, isFalse);
    });

    test('feePaid defaults to false', () {
      expect(student.feePaid, isFalse);
      expect(student.feeLabel, 'Unpaid');
    });

    test('copyWith replaces only the given fields', () {
      final updated = student.copyWith(feePaid: true);
      expect(updated.feePaid, isTrue);
      expect(updated.feeLabel, 'Paid');
      expect(updated.name, 'Ali Raza');
    });
  });
}
