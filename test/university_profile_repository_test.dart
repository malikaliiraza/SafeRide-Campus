import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/branding/data/university_profile_repository.dart';
import 'package:saferide_campus/features/branding/models/university_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  const saved = UniversityProfile(
    name: 'Lahore University',
    tagline: 'Main Campus',
    brandColorKey: 'navy',
  );

  test('starts at the default profile', () async {
    final repository = UniversityProfileRepository();
    await repository.load();
    expect(repository.profile, UniversityProfile.defaultProfile);
    expect(repository.profile.name, 'Riphah International University');
    expect(repository.profile.tagline, 'Sahiwal Campus');
  });

  test('save persists and a fresh repository load restores it', () async {
    final repository = UniversityProfileRepository();
    await repository.load();
    await repository.saveProfile(saved);

    final reloaded = UniversityProfileRepository();
    await reloaded.load();
    expect(reloaded.profile, saved);
    expect(reloaded.profile.name, 'Lahore University');
    expect(reloaded.profile.tagline, 'Main Campus');
    expect(reloaded.profile.brandColorKey, 'navy');
  });

  test('reset restores the default profile', () async {
    final repository = UniversityProfileRepository();
    await repository.load();
    await repository.saveProfile(saved);
    expect(repository.profile, saved);

    await repository.resetToDefault();
    expect(repository.profile, UniversityProfile.defaultProfile);

    final reloaded = UniversityProfileRepository();
    await reloaded.load();
    expect(reloaded.profile, UniversityProfile.defaultProfile);
  });

  test('corrupt stored JSON loads as the default, not a crash', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      UniversityProfileRepository.profileKey: 'not-json',
    });
    final repository = UniversityProfileRepository();
    await repository.load();
    expect(repository.profile, UniversityProfile.defaultProfile);
  });

  test('stored profile with an unknown colour key loads with teal', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      UniversityProfileRepository.profileKey: jsonEncode(<String, dynamic>{
        'name': 'Lahore University',
        'tagline': 'Main Campus',
        'brandColorKey': 'chartreuse',
      }),
    });
    final repository = UniversityProfileRepository();
    await repository.load();
    expect(repository.profile.name, 'Lahore University');
    expect(repository.profile.brandColorKey, 'teal');
  });
}
