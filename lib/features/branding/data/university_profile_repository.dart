import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/university_profile.dart';

/// Persists the university profile — name, tagline and brand colour —
/// on this device, so the transport office's branding survives restarts
/// with no account or backend.
///
/// The profile starts at [UniversityProfile.defaultProfile] (Riphah
/// International University, Sahiwal Campus) until a stored profile is
/// loaded. Storage is one JSON string in SharedPreferences. A corrupt
/// stored entry loads as the default profile, never a crash.
class UniversityProfileRepository extends ChangeNotifier {
  UniversityProfileRepository();

  static const String profileKey = 'saferide_university_profile_v1';

  UniversityProfile _profile = UniversityProfile.defaultProfile;

  /// The current profile — the default until [load] reads a stored one.
  UniversityProfile get profile => _profile;

  /// Loads the stored profile from this device. Call once at startup.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(profileKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _profile = UniversityProfile.fromJson(decoded);
        }
      } catch (_) {
        // A corrupt stored profile loads as the default, never a crash.
        _profile = UniversityProfile.defaultProfile;
      }
    }
    notifyListeners();
  }

  /// Saves [profile] as the university profile and notifies listeners.
  Future<void> saveProfile(UniversityProfile profile) async {
    _profile = profile;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(profileKey, jsonEncode(profile.toJson()));
    notifyListeners();
  }

  /// Restores the default profile (Riphah International University,
  /// Sahiwal Campus) and saves it.
  Future<void> resetToDefault() async {
    await saveProfile(UniversityProfile.defaultProfile);
  }
}
