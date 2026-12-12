import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/bus_route.dart';
import '../../domain/delay_predictor.dart';
import '../../../trips/data/models/recorded_trip.dart';
import '../../../trips/data/trip_history_service.dart';

/// Holds the routes shown on the home screen and their delay predictions.
///
/// v0.1.0 shipped with clearly marked sample routes only, and no real
/// university timetable is bundled. Since v0.2, trips actually completed
/// on this device ([TripHistoryService]) replace the bundled sample delays
/// for that route, so predictions learn from real history.
///
/// Since v0.12.0 the transport office can also define its own custom
/// routes from the admin dashboard. Custom routes are saved on this
/// device only (SharedPreferences, [customRoutesKey]) and listed after
/// the sample routes in the order they were added. The sample routes
/// stay bundled and read-only: they cannot be edited or deleted. A
/// backend feed replacing [sampleRoutes], or syncing custom routes to
/// other phones, is roadmap.
class RouteRepository extends ChangeNotifier {
  RouteRepository({List<BusRoute>? routes, TripHistoryService? history})
      : _routes = List<BusRoute>.of(routes ?? sampleRoutes),
        _history = history ?? const TripHistoryService();

  /// Where the office's custom routes are stored, as a JSON list.
  static const String customRoutesKey = 'saferide_custom_routes_v1';

  List<BusRoute> _routes;

  final TripHistoryService _history;

  /// Routes whose predictions now come from trips recorded on this device
  /// rather than the bundled sample delays.
  final Set<String> _recordedRouteIds = <String>{};

  /// Every route shown in the app: the sample routes first, in their
  /// bundled order, then the office's custom routes in the order they
  /// were added.
  List<BusRoute> get routes => List.unmodifiable(_routes);

  /// Only the routes the transport office defined itself.
  List<BusRoute> get customRoutes {
    return List.unmodifiable(_routes.where((route) => route.isCustom));
  }

  /// True when the office has added at least one route of its own.
  bool get hasCustomRoutes => _routes.any((route) => route.isCustom);

  static const List<BusRoute> sampleRoutes = <BusRoute>[
    BusRoute(
      id: 'route-a',
      name: 'Route A',
      from: 'City Centre',
      to: 'Main Campus',
      departureMinutes: 450, // 7:30 AM
      observedDelaysMinutes: <int>[4, 6, 5, 9, 7],
    ),
    BusRoute(
      id: 'route-b',
      name: 'Route B',
      from: 'Railway Station',
      to: 'Main Campus',
      departureMinutes: 480, // 8:00 AM
      observedDelaysMinutes: <int>[0, 1, 0, 2, 1],
    ),
    BusRoute(
      id: 'route-c',
      name: 'Route C',
      from: 'Main Campus',
      to: 'City Centre',
      departureMinutes: 1020, // 5:00 PM
      observedDelaysMinutes: <int>[12, 15, 11, 14],
    ),
  ];

  /// Loads the office's custom routes saved on this device and appends
  /// them after the sample routes. Call once at startup, before
  /// [loadRecordedHistory], so recorded trips can fold their delays
  /// into custom routes too.
  ///
  /// Corrupt stored JSON loads as no custom routes, never a crash; a
  /// single bad entry is skipped rather than wiping the rest. Entries
  /// whose id collides with a sample route or an earlier custom route
  /// are skipped, and every loaded entry is marked custom, because
  /// only custom routes are ever stored. Any delays already folded in
  /// for a route id are kept.
  Future<void> loadCustomRoutes() async {
    final prefs = await SharedPreferences.getInstance();
    final loaded = _decodeCustomRoutes(prefs.getString(customRoutesKey));
    final existingDelays = <String, List<int>>{
      for (final route in _routes) route.id: route.observedDelaysMinutes,
    };
    _routes = <BusRoute>[
      ..._routes.where((route) => !route.isCustom),
      for (final route in loaded)
        route.copyWith(
          observedDelaysMinutes: existingDelays[route.id] ?? const <int>[],
        ),
    ];
    notifyListeners();
  }

  List<BusRoute> _decodeCustomRoutes(String? raw) {
    if (raw == null) return <BusRoute>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <BusRoute>[];
      final sampleIds = sampleRoutes.map((route) => route.id).toSet();
      final seenIds = <String>{};
      final items = <BusRoute>[];
      for (final entry in decoded) {
        try {
          if (entry is! Map<String, dynamic>) continue;
          final route = BusRoute.fromJson(entry).copyWith(isCustom: true);
          if (sampleIds.contains(route.id)) continue;
          if (!seenIds.add(route.id)) continue;
          items.add(route);
        } catch (_) {
          // One bad stored route must not wipe the rest of the list.
        }
      }
      return items;
    } catch (_) {
      return <BusRoute>[];
    }
  }

  Future<void> _persistCustomRoutes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      customRoutesKey,
      jsonEncode(customRoutes.map((route) => route.toJson()).toList()),
    );
  }

  /// A unique id for a new custom route, from the current time. If two
  /// routes are added within the same millisecond, the number is
  /// stepped up until it is free, so ids never collide.
  String _nextCustomRouteId() {
    var millis = DateTime.now().millisecondsSinceEpoch;
    var id = 'custom-$millis';
    while (_routes.any((route) => route.id == id)) {
      millis++;
      id = 'custom-$millis';
    }
    return id;
  }

  /// Adds a route the transport office defined itself, appended after
  /// the sample routes and any custom routes added earlier. The new
  /// route starts with no observed delays, so its prediction is on time
  /// with no history until trips on it are recorded on this device.
  ///
  /// Throws an [ArgumentError] and stores nothing when the definition
  /// fails [BusRoute.validate].
  Future<BusRoute> addRoute({
    required String name,
    required String from,
    required String to,
    required int departureMinutes,
  }) async {
    final errors = BusRoute.validate(
      name: name,
      from: from,
      to: to,
      departureMinutes: departureMinutes,
    );
    if (errors.isNotEmpty) {
      throw ArgumentError('Invalid route definition: $errors');
    }
    final route = BusRoute(
      id: _nextCustomRouteId(),
      name: name.trim(),
      from: from.trim(),
      to: to.trim(),
      departureMinutes: departureMinutes,
      isCustom: true,
    );
    _routes = <BusRoute>[..._routes, route];
    await _persistCustomRoutes();
    notifyListeners();
    return route;
  }

  /// Saves an edited custom route, keeping its id, its custom flag and
  /// the delays recorded for it on this device. Returns false and
  /// changes nothing when the id is unknown or belongs to a sample
  /// route, which can never be edited. Throws an [ArgumentError] when
  /// the new definition fails [BusRoute.validate].
  Future<bool> updateRoute(BusRoute route) async {
    final index = _routes.indexWhere((current) => current.id == route.id);
    if (index < 0 || !_routes[index].isCustom) return false;
    final errors = BusRoute.validate(
      name: route.name,
      from: route.from,
      to: route.to,
      departureMinutes: route.departureMinutes,
    );
    if (errors.isNotEmpty) {
      throw ArgumentError('Invalid route definition: $errors');
    }
    final updated = _routes[index].copyWith(
      name: route.name.trim(),
      from: route.from.trim(),
      to: route.to.trim(),
      departureMinutes: route.departureMinutes,
    );
    _routes = <BusRoute>[..._routes]..[index] = updated;
    await _persistCustomRoutes();
    notifyListeners();
    return true;
  }

  /// Deletes a custom route. Returns false and changes nothing when
  /// the id is unknown or belongs to a sample route, which can never
  /// be deleted.
  Future<bool> deleteRoute(String routeId) async {
    final index = _routes.indexWhere((route) => route.id == routeId);
    if (index < 0 || !_routes[index].isCustom) return false;
    _routes = _routes.where((route) => route.id != routeId).toList();
    _recordedRouteIds.remove(routeId);
    await _persistCustomRoutes();
    notifyListeners();
    return true;
  }

  /// True when this route's delays come from trips recorded on the device.
  bool usesRecordedHistory(String routeId) {
    return _recordedRouteIds.contains(routeId);
  }

  /// Loads trips recorded on this device and replaces the bundled sample
  /// delays with the real recorded delays for any route that has them.
  Future<void> loadRecordedHistory() async {
    var changed = false;
    for (final route in _routes) {
      final delays = await _history.delaysFor(route.id);
      if (delays.isEmpty) continue;
      _routes = _routes
          .map(
            (current) => current.id == route.id
                ? current.copyWith(observedDelaysMinutes: delays)
                : current,
          )
          .toList();
      _recordedRouteIds.add(route.id);
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// All trips recorded on this device, newest last, and the admin
  /// reports screen reads them from here.
  Future<List<RecordedTrip>> recordedTrips() => _history.allTrips();

  /// Records a trip completed on this device: persists it, then folds its
  /// delay into the route's history so the next prediction learns from it.
  Future<void> recordCompletedTrip(RecordedTrip trip) async {
    await _history.recordTrip(trip);
    recordDelay(trip.routeId, trip.actualDelayMinutes);
    _recordedRouteIds.add(trip.routeId);
  }

  DelayPrediction predictionFor(BusRoute route) {
    return const DelayPredictor().predict(route);
  }

  /// Records a newly observed delay for a route (newest last), keeping at
  /// most the last 30 observations.
  void recordDelay(String routeId, int delayMinutes) {
    _routes = _routes.map((route) {
      if (route.id != routeId) return route;
      final updated = <int>[
        ...route.observedDelaysMinutes,
        delayMinutes,
      ];
      if (updated.length > 30) {
        updated.removeRange(0, updated.length - 30);
      }
      return route.copyWith(observedDelaysMinutes: updated);
    }).toList();
    notifyListeners();
  }
}
