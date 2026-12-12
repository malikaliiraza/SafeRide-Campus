import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:saferide_campus/features/admin/data/admin_repository.dart';
import 'package:saferide_campus/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:saferide_campus/features/admin/presentation/route_entry_sheet.dart';
import 'package:saferide_campus/features/branding/data/university_profile_repository.dart';
import 'package:saferide_campus/features/routes/data/models/bus_route.dart';
import 'package:saferide_campus/features/routes/data/repositories/route_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  /// Opens the route sheet from a button and records what it pops with.
  Future<List<BusRoute?>> pumpSheet(
    WidgetTester tester, {
    BusRoute? existingRoute,
  }) async {
    final results = <BusRoute?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  final result = await showModalBottomSheet<BusRoute?>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) =>
                        RouteEntrySheet(existingRoute: existingRoute),
                  );
                  results.add(result);
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return results;
  }

  testWidgets('saving an empty form shows errors and saves nothing',
      (tester) async {
    final results = await pumpSheet(tester);

    expect(find.text('Add route'), findsOneWidget);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    expect(find.text('Route name is required'), findsOneWidget);
    expect(find.text('From is required'), findsOneWidget);
    expect(find.text('To is required'), findsOneWidget);
    expect(find.text('Please fix the highlighted fields.'), findsOneWidget);
    expect(results, isEmpty);
  });

  testWidgets('a filled form pops with the new route definition',
      (tester) async {
    final results = await pumpSheet(tester);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Route D');
    await tester.enterText(fields.at(1), 'Hostel Gate');
    await tester.enterText(fields.at(2), 'Main Campus');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    expect(results.length, 1);
    final route = results.single!;
    expect(route.id, isEmpty);
    expect(route.name, 'Route D');
    expect(route.from, 'Hostel Gate');
    expect(route.to, 'Main Campus');
    expect(route.departureMinutes, 480);
    expect(route.isCustom, isTrue);
  });

  testWidgets('the departure time can be picked', (tester) async {
    final results = await pumpSheet(tester);

    expect(find.text('Departure time'), findsOneWidget);
    expect(find.text('8:00 AM'), findsOneWidget);
    await tester.tap(find.text('Departure time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Route D');
    await tester.enterText(fields.at(1), 'Hostel Gate');
    await tester.enterText(fields.at(2), 'Main Campus');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    expect(results.single!.departureMinutes, 480);
  });

  testWidgets('editing pre-fills the route and keeps its id', (tester) async {
    const existing = BusRoute(
      id: 'custom-123',
      name: 'Route D',
      from: 'Hostel Gate',
      to: 'Main Campus',
      departureMinutes: 435,
      isCustom: true,
    );
    final results = await pumpSheet(tester, existingRoute: existing);

    expect(find.text('Edit route'), findsOneWidget);
    expect(find.text('Route D'), findsOneWidget);
    expect(find.text('7:15 AM'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Route D2');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save changes'));
    await tester.pumpAndSettle();

    expect(results.single!.id, 'custom-123');
    expect(results.single!.name, 'Route D2');
    expect(results.single!.departureMinutes, 435);
  });

  testWidgets(
      'dashboard adds, labels, edits and deletes a custom route, '
      'and sample routes stay read-only', (tester) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final routes = RouteRepository();
    final admin = AdminRepository();
    await admin.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<RouteRepository>.value(value: routes),
          ChangeNotifierProvider<AdminRepository>.value(value: admin),
          ChangeNotifierProvider<UniversityProfileRepository>.value(
            value: UniversityProfileRepository(),
          ),
        ],
        child: const MaterialApp(home: AdminDashboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Sample routes are labelled and have no edit or delete action.
    expect(find.text('Sample'), findsNWidgets(3));
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);

    // Add a route through the form.
    await tester.tap(find.text('Add route'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Route D');
    await tester.enterText(fields.at(1), 'Hostel Gate');
    await tester.enterText(fields.at(2), 'Main Campus');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
    await tester.pumpAndSettle();

    expect(routes.customRoutes.length, 1);
    expect(find.text('Route D'), findsOneWidget);
    expect(find.text('Your route'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);

    // Edit it through its edit action.
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Route D2');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save changes'));
    await tester.pumpAndSettle();

    expect(routes.customRoutes.single.name, 'Route D2');
    expect(find.text('Route D2'), findsOneWidget);

    // Delete it, confirming in the dialog.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Delete Route D2?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(routes.customRoutes, isEmpty);
    expect(find.text('Route D2'), findsNothing);
    expect(find.text('Sample'), findsNWidgets(3));
  });
}
