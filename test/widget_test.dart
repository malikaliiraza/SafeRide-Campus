import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/admin/data/admin_repository.dart';
import 'package:saferide_campus/features/routes/data/repositories/route_repository.dart';
import 'package:saferide_campus/main.dart';

void main() {
  testWidgets('home screen shows the app title and sample routes',
      (tester) async {
    await tester.pumpWidget(
      SafeRideCampusApp(
        repository: RouteRepository(),
        adminRepository: AdminRepository(),
      ),
    );
    await tester.pump();

    expect(find.text('SafeRide Campus'), findsWidgets);
    expect(find.text('Parent safe-arrival alerts'), findsOneWidget);
    // The university header card pushes "My bus pass" below the fold in
    // the default test viewport, like Routes B and C already were — so
    // scroll to it before scrolling further down to "Today's routes".
    await tester.scrollUntilVisible(find.text('My bus pass'), 200);
    expect(find.text('My bus pass'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Driver mode'), 200);
    expect(find.text('Driver mode'), findsOneWidget);
    // The SOS card pushes "Today's routes" below the fold in the default
    // test viewport, like Routes B and C already were.
    await tester.scrollUntilVisible(find.text("Today's routes"), 200);
    expect(find.text("Today's routes"), findsOneWidget);
    expect(find.text('Scan ticket (conductor)'), findsOneWidget);
    // The driver mode card pushes Route A below the fold in the default
    // test viewport, like Routes B and C already were.
    await tester.scrollUntilVisible(find.text('Route A'), 200);
    expect(find.text('Route A'), findsOneWidget);
    // The bus pass card pushes Route B below the fold in the default
    // test viewport, like Route C was already.
    await tester.scrollUntilVisible(find.text('Route B'), 200);
    expect(find.text('Route B'), findsOneWidget);
    // Route C sits below the fold in the default test viewport.
    await tester.scrollUntilVisible(find.text('Route C'), 200);
    expect(find.text('Route C'), findsOneWidget);
    expect(find.text('Start trip'), findsWidgets);
    expect(find.text('Show my ticket'), findsWidgets);
  });
}
