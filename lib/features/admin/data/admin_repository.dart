import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/admin_bus.dart';
import '../models/admin_driver.dart';
import '../models/admin_student.dart';

/// Persists the transport office's records — buses, drivers and students —
/// on this device, so the admin dashboard survives restarts with no
/// account or backend.
///
/// The lists start empty: the app never bundles real buses, drivers or
/// students, and the office adds its own records. Storage is one JSON
/// string per list in SharedPreferences — fully offline. A corrupt stored
/// entry loads as an empty list, never a crash.
class AdminRepository extends ChangeNotifier {
  AdminRepository();

  static const String busesKey = 'saferide_admin_buses_v1';
  static const String driversKey = 'saferide_admin_drivers_v1';
  static const String studentsKey = 'saferide_admin_students_v1';

  List<AdminBus> _buses = <AdminBus>[];
  List<AdminDriver> _drivers = <AdminDriver>[];
  List<AdminStudent> _students = <AdminStudent>[];

  List<AdminBus> get buses => List.unmodifiable(_buses);
  List<AdminDriver> get drivers => List.unmodifiable(_drivers);
  List<AdminStudent> get students => List.unmodifiable(_students);

  int get busCount => _buses.length;
  int get driverCount => _drivers.length;
  int get studentCount => _students.length;

  /// Students registered on the given route.
  List<AdminStudent> studentsOnRoute(String routeId) {
    return _students.where((student) => student.routeId == routeId).toList();
  }

  /// Drivers assigned to the given bus.
  List<AdminDriver> driversOnBus(String busId) {
    return _drivers.where((driver) => driver.assignedBusId == busId).toList();
  }

  /// Loads all three lists from storage. Call once at startup.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _buses = _decodeList<AdminBus>(
      prefs.getString(busesKey),
      AdminBus.fromJson,
    );
    _drivers = _decodeList<AdminDriver>(
      prefs.getString(driversKey),
      AdminDriver.fromJson,
    );
    _students = _decodeList<AdminStudent>(
      prefs.getString(studentsKey),
      AdminStudent.fromJson,
    );
    notifyListeners();
  }

  /// A corrupt stored entry loads as an empty list, never a crash; a
  /// single bad record is dropped rather than wiping the whole list.
  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    if (raw == null) return <T>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <T>[];
      final items = <T>[];
      for (final entry in decoded) {
        try {
          if (entry is Map<String, dynamic>) items.add(fromJson(entry));
        } catch (_) {
          // One bad record must not wipe the rest of the list.
        }
      }
      return items;
    } catch (_) {
      return <T>[];
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      busesKey,
      jsonEncode(_buses.map((bus) => bus.toJson()).toList()),
    );
    await prefs.setString(
      driversKey,
      jsonEncode(_drivers.map((driver) => driver.toJson()).toList()),
    );
    await prefs.setString(
      studentsKey,
      jsonEncode(_students.map((student) => student.toJson()).toList()),
    );
  }

  /// Next id for a new record, e.g. "BUS-483920": the prefix plus six
  /// digits from the current time, so ids are unique in practice.
  String nextId(String prefix) {
    final millis = DateTime.now().millisecondsSinceEpoch % 1000000;
    return '$prefix-${millis.toString().padLeft(6, '0')}';
  }

  Future<void> addBus(AdminBus bus) async {
    _buses = <AdminBus>[..._buses, bus];
    await _persist();
    notifyListeners();
  }

  Future<void> updateBus(AdminBus bus) async {
    _buses = _buses.map((current) {
      return current.id == bus.id ? bus : current;
    }).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> removeBus(String id) async {
    _buses = _buses.where((bus) => bus.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> addDriver(AdminDriver driver) async {
    _drivers = <AdminDriver>[..._drivers, driver];
    await _persist();
    notifyListeners();
  }

  Future<void> updateDriver(AdminDriver driver) async {
    _drivers = _drivers.map((current) {
      return current.id == driver.id ? driver : current;
    }).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> removeDriver(String id) async {
    _drivers = _drivers.where((driver) => driver.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> addStudent(AdminStudent student) async {
    _students = <AdminStudent>[..._students, student];
    await _persist();
    notifyListeners();
  }

  Future<void> updateStudent(AdminStudent student) async {
    _students = _students.map((current) {
      return current.id == student.id ? student : current;
    }).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> removeStudent(String id) async {
    _students = _students.where((student) => student.id != id).toList();
    await _persist();
    notifyListeners();
  }
}
