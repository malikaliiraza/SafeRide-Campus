import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/routes/data/models/bus_route.dart';
import 'package:saferide_campus/features/routes/data/repositories/route_repository.dart';
import 'package:saferide_campus/features/routes/domain/delay_predictor.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<BusRoute> addRouteD(RouteRepository repository) {
    return repository.addRoute(
      name: '  Route D  ',
      from: ' Hostel Gate ',
      to: 'Main Campus',
      departureMinutes: 435,
    );
  }

  test('starts with the three sample routes and no custom routes', () {
    final repository = RouteRepository();

    expect(repository.routes.length, 3);
    expect(repository.routes.every((route) => !route.isCustom), isTrue);
    expect(repository.customRoutes, isEmpty);
    expect(repository.hasCustomRoutes, isFalse);
  });

  test('adding a route appends it after the samples, trimmed', () async {
    final repository = RouteRepository();
    var notifications = 0;
    repository.addListener(() => notifications++);

    final added = await addRouteD(repository);

    expect(added.isCustom, isTrue);
    expect(added.name, 'Route D');
    expect(added.from, 'Hostel Gate');
    expect(added.observedDelaysMinutes, isEmpty);
    expect(repository.routes.length, 4);
    expect(repository.routes.last.id, added.id);
    expect(repository.customRoutes.single.id, added.id);
    expect(repository.hasCustomRoutes, isTrue);
    expect(notifications, 1);
  });

  test('a new custom route predicts on time with no history', () async {
    final repository = RouteRepository();
    final added = await addRouteD(repository);

    final prediction = repository.predictionFor(added);
    expect(prediction.predictedDelayMinutes, 0);
    expect(prediction.confidence, DelayConfidence.none);
    expect(prediction.isOnTime, isTrue);
  });

  test('custom routes persist and reload after the samples', () async {
    final repository = RouteRepository();
    final first = await addRouteD(repository);
    final second = await repository.addRoute(
      name: 'Route E',
      from: 'Main Campus',
      to: 'Hostel Gate',
      departureMinutes: 1050,
    );
    expect(first.id, isNot(second.id));

    final prefs = await SharedPreferences.getInstance();
    final stored = jsonDecode(
      prefs.getString(RouteRepository.customRoutesKey)!,
    ) as List<dynamic>;
    expect(stored.length, 2);

    final reloaded = RouteRepository();
    await reloaded.loadCustomRoutes();

    expect(reloaded.routes.length, 5);
    expect(
      reloaded.routes.map((route) => route.id),
      <String>['route-a', 'route-b', 'route-c', first.id, second.id],
    );
    final restored = reloaded.customRoutes.first;
    expect(restored.name, 'Route D');
    expect(restored.from, 'Hostel Gate');
    expect(restored.departureMinutes, 435);
    expect(restored.isCustom, isTrue);
    expect(restored.observedDelaysMinutes, isEmpty);
  });

  test('adding an invalid route throws and stores nothing', () async {
    final repository = RouteRepository();

    await expectLater(
      repository.addRoute(
        name: ' ',
        from: 'A',
        to: 'B',
        departureMinutes: 60,
      ),
      throwsArgumentError,
    );
    await expectLater(
      repository.addRoute(
        name: 'Route D',
        from: 'A',
        to: 'B',
        departureMinutes: 1440,
      ),
      throwsArgumentError,
    );
    expect(repository.routes.length, 3);

    final reloaded = RouteRepository();
    await reloaded.loadCustomRoutes();
    expect(reloaded.customRoutes, isEmpty);
  });

  test('updating a custom route saves and keeps recorded delays', () async {
    final repository = RouteRepository();
    final added = await addRouteD(repository);
    repository.recordDelay(added.id, 6);

    final updated = await repository.updateRoute(
      added.copyWith(
        name: 'Route D Express',
        departureMinutes: 420,
        isCustom: false,
        observedDelaysMinutes: const <int>[],
      ),
    );

    expect(updated, isTrue);
    final route = repository.customRoutes.single;
    expect(route.name, 'Route D Express');
    expect(route.departureMinutes, 420);
    expect(route.isCustom, isTrue);
    expect(route.observedDelaysMinutes, <int>[6]);

    final reloaded = RouteRepository();
    await reloaded.loadCustomRoutes();
    expect(reloaded.customRoutes.single.name, 'Route D Express');
    expect(reloaded.customRoutes.single.departureMinutes, 420);
  });

  test('sample routes cannot be edited or deleted', () async {
    final repository = RouteRepository();
    final sample = repository.routes.first;

    expect(
      await repository.updateRoute(sample.copyWith(name: 'Renamed')),
      isFalse,
    );
    expect(await repository.deleteRoute(sample.id), isFalse);
    expect(repository.routes.first.name, 'Route A');
    expect(repository.routes.length, 3);
  });

  test('updating or deleting an unknown route changes nothing', () async {
    final repository = RouteRepository();

    expect(
      await repository.updateRoute(
        const BusRoute(
          id: 'custom-missing',
          name: 'Route Z',
          from: 'A',
          to: 'B',
          departureMinutes: 60,
          isCustom: true,
        ),
      ),
      isFalse,
    );
    expect(await repository.deleteRoute('custom-missing'), isFalse);
    expect(repository.routes.length, 3);
  });

  test('updating a custom route to an invalid definition throws', () async {
    final repository = RouteRepository();
    final added = await addRouteD(repository);

    await expectLater(
      repository.updateRoute(added.copyWith(name: ' ')),
      throwsArgumentError,
    );
    expect(repository.customRoutes.single.name, 'Route D');
  });

  test('deleting a custom route removes it and persists', () async {
    final repository = RouteRepository();
    final added = await addRouteD(repository);

    expect(await repository.deleteRoute(added.id), isTrue);
    expect(repository.routes.length, 3);
    expect(repository.hasCustomRoutes, isFalse);

    final reloaded = RouteRepository();
    await reloaded.loadCustomRoutes();
    expect(reloaded.customRoutes, isEmpty);
  });

  test('corrupt stored JSON loads as no custom routes', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      RouteRepository.customRoutesKey: 'not json at all {{{',
    });
    final repository = RouteRepository();

    await repository.loadCustomRoutes();

    expect(repository.routes.length, 3);
    expect(repository.customRoutes, isEmpty);
  });

  test('a corrupt entry is skipped and the rest still load', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      RouteRepository.customRoutesKey: jsonEncode(<Object?>[
        <String, dynamic>{
          'id': 'custom-1',
          'name': 'Route D',
          'from': 'Hostel Gate',
          'to': 'Main Campus',
          'departureMinutes': 435,
          'isCustom': true,
        },
        <String, dynamic>{'id': 'custom-broken'},
        'not a route',
        <String, dynamic>{
          'id': 'route-a',
          'name': 'Impostor',
          'from': 'A',
          'to': 'B',
          'departureMinutes': 60,
          'isCustom': true,
        },
        <String, dynamic>{
          'id': 'custom-1',
          'name': 'Duplicate',
          'from': 'A',
          'to': 'B',
          'departureMinutes': 60,
          'isCustom': true,
        },
      ]),
    });
    final repository = RouteRepository();

    await repository.loadCustomRoutes();

    expect(repository.customRoutes.length, 1);
    expect(repository.customRoutes.single.name, 'Route D');
    expect(repository.routes.first.name, 'Route A');
  });

  test('loading twice does not duplicate custom routes', () async {
    final repository = RouteRepository();
    await addRouteD(repository);

    await repository.loadCustomRoutes();
    await repository.loadCustomRoutes();

    expect(repository.routes.length, 4);
    expect(repository.customRoutes.length, 1);
  });
}
