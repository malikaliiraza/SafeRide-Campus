import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/core/app_localization.dart';
import 'package:saferide_campus/features/admin/data/admin_repository.dart';
import 'package:saferide_campus/features/routes/data/repositories/route_repository.dart';
import 'package:saferide_campus/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(() {
    AppLocalizations.setCurrent(AppLanguage.english);
  });

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(
      SafeRideCampusApp(
        repository: RouteRepository(),
        adminRepository: AdminRepository(),
      ),
    );
    await tester.pump();
  }

  testWidgets('the language switcher flips the home screen to Urdu',
      (tester) async {
    await pumpHome(tester);

    // English by default.
    expect(find.text('Parent safe-arrival alerts'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);

    // Switch to Urdu: the whole home screen changes at once.
    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();

    expect(find.text('والدین کے لیے محفوظ آمد کی اطلاع'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('میرا بس پاس'), 200);
    expect(find.text('میرا بس پاس'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('آج کے روٹس'), 200);
    expect(find.text('آج کے روٹس'), findsOneWidget);
    expect(find.text('My bus pass'), findsNothing);
    expect(find.text("Today's routes"), findsNothing);

    // Switch back to English: scroll the switcher back into view first.
    await tester.scrollUntilVisible(find.text('English'), -200);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Parent safe-arrival alerts'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('My bus pass'), 200);
    expect(find.text('My bus pass'), findsOneWidget);
    expect(find.text('میرا بس پاس'), findsNothing);
  });

  testWidgets('the switcher shows Urdu when Urdu was saved before',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      LanguageService.storageKey: 'ur',
    });
    final languageService = await LanguageService.load();
    await tester.pumpWidget(
      SafeRideCampusApp(
        repository: RouteRepository(),
        adminRepository: AdminRepository(),
        languageService: languageService,
      ),
    );
    await tester.pump();

    expect(find.text('والدین کے لیے محفوظ آمد کی اطلاع'), findsOneWidget);
    expect(find.text('Parent safe-arrival alerts'), findsNothing);
  });
}
