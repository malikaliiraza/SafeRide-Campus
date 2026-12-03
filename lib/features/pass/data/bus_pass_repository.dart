import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/bus_pass.dart';

/// Persists the student's semester bus pass on this device, so the fee
/// record and digital pass survive restarts with no account or backend.
///
/// Storage is one JSON string in SharedPreferences — fully offline. A
/// corrupt entry loads as no pass, never fatal.
class BusPassRepository {
  const BusPassRepository();

  static const String _storageKey = 'saferide_bus_pass_v1';

  Future<BusPass?> loadPass() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return null;
    try {
      return BusPass.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // A corrupt pass must not crash the home screen.
      return null;
    }
  }

  Future<void> savePass(BusPass pass) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(pass.toJson()));
  }

  Future<void> clearPass() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  /// Next serial for a newly created pass, so every pass QR is unique.
  String nextSerial() {
    final millis = DateTime.now().millisecondsSinceEpoch % 1000000;
    return 'SRP-${millis.toString().padLeft(6, '0')}';
  }
}
