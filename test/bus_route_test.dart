import 'package:flutter_test/flutter_test.dart';
import 'package:saferide_campus/features/routes/data/models/bus_route.dart';

void main() {
  const customRoute = BusRoute(
    id: 'custom-123',
    name: 'Route D',
    from: 'Hostel Gate',
    to: 'Main Campus',
    departureMinutes: 435, // 7:15 AM
    isCustom: true,
    observedDelaysMinutes: <int>[3, 5],
  );

  group('JSON', () {
    test('a custom route round-trips through JSON', () {
      final restored = BusRoute.fromJson(customRoute.toJson());

      expect(restored.id, 'custom-123');
      expect(restored.name, 'Route D');
      expect(restored.from, 'Hostel Gate');
      expect(restored.to, 'Main Campus');
      expect(restored.departureMinutes, 435);
      expect(restored.isCustom, isTrue);
    });

    test('observed delays are not persisted with the route', () {
      expect(customRoute.toJson(), isNot(contains('observedDelaysMinutes')));
      final restored = BusRoute.fromJson(customRoute.toJson());
      expect(restored.observedDelaysMinutes, isEmpty);
    });

    test('a route is a sample route by default', () {
      const sample = BusRoute(
        id: 'route-x',
        name: 'Route X',
        from: 'A',
        to: 'B',
        departureMinutes: 60,
      );
      expect(sample.isCustom, isFalse);
      expect(BusRoute.fromJson(sample.toJson()).isCustom, isFalse);
    });

    test('stored JSON without isCustom loads as a sample route', () {
      final restored = BusRoute.fromJson(<String, dynamic>{
        'id': 'old-1',
        'name': 'Old Route',
        'from': 'A',
        'to': 'B',
        'departureMinutes': 60,
      });
      expect(restored.isCustom, isFalse);
    });

    test('malformed stored JSON throws', () {
      expect(
        () => BusRoute.fromJson(<String, dynamic>{'id': 'x'}),
        throwsA(anything),
      );
      expect(
        () => BusRoute.fromJson(<String, dynamic>{
          'id': 'x',
          'name': 'Route X',
          'from': 'A',
          'to': 'B',
          'departureMinutes': '7:30',
          'isCustom': true,
        }),
        throwsA(anything),
      );
    });

    test('stored JSON with invalid values throws', () {
      expect(
        () => BusRoute.fromJson(<String, dynamic>{
          'id': 'x',
          'name': '   ',
          'from': 'A',
          'to': 'B',
          'departureMinutes': 60,
          'isCustom': true,
        }),
        throwsFormatException,
      );
      expect(
        () => BusRoute.fromJson(<String, dynamic>{
          'id': 'x',
          'name': 'Route X',
          'from': 'A',
          'to': 'B',
          'departureMinutes': 1440,
          'isCustom': true,
        }),
        throwsFormatException,
      );
    });
  });

  group('validation', () {
    List<BusRouteValidationError> validate({
      String name = 'Route D',
      String from = 'Hostel Gate',
      String to = 'Main Campus',
      int departureMinutes = 435,
    }) {
      return BusRoute.validate(
        name: name,
        from: from,
        to: to,
        departureMinutes: departureMinutes,
      );
    }

    test('a complete definition is valid', () {
      expect(validate(), isEmpty);
      expect(customRoute.isValidDefinition, isTrue);
    });

    test('blank and whitespace-only fields are rejected', () {
      expect(
        validate(name: '  '),
        <BusRouteValidationError>[BusRouteValidationError.nameEmpty],
      );
      expect(
        validate(from: ''),
        <BusRouteValidationError>[BusRouteValidationError.fromEmpty],
      );
      expect(
        validate(to: ' \t '),
        <BusRouteValidationError>[BusRouteValidationError.toEmpty],
      );
    });

    test('over-long fields are rejected, at the limit is fine', () {
      expect(
        validate(name: 'a' * (BusRoute.maxNameLength + 1)),
        <BusRouteValidationError>[BusRouteValidationError.nameTooLong],
      );
      expect(validate(name: 'a' * BusRoute.maxNameLength), isEmpty);
      expect(
        validate(from: 'a' * (BusRoute.maxPlaceLength + 1)),
        <BusRouteValidationError>[BusRouteValidationError.fromTooLong],
      );
      expect(
        validate(to: 'a' * (BusRoute.maxPlaceLength + 1)),
        <BusRouteValidationError>[BusRouteValidationError.toTooLong],
      );
      expect(validate(from: 'a' * BusRoute.maxPlaceLength), isEmpty);
    });

    test('departure must be a time of day', () {
      expect(validate(departureMinutes: 0), isEmpty);
      expect(validate(departureMinutes: 1439), isEmpty);
      expect(
        validate(departureMinutes: -1),
        <BusRouteValidationError>[
          BusRouteValidationError.departureOutOfRange,
        ],
      );
      expect(
        validate(departureMinutes: 1440),
        <BusRouteValidationError>[
          BusRouteValidationError.departureOutOfRange,
        ],
      );
    });

    test('every problem is reported, in field order', () {
      expect(
        validate(name: '', from: '', to: '', departureMinutes: 2000),
        <BusRouteValidationError>[
          BusRouteValidationError.nameEmpty,
          BusRouteValidationError.fromEmpty,
          BusRouteValidationError.toEmpty,
          BusRouteValidationError.departureOutOfRange,
        ],
      );
    });
  });

  test('copyWith replaces only the given fields', () {
    final edited = customRoute.copyWith(
      name: 'Route E',
      departureMinutes: 500,
    );

    expect(edited.id, customRoute.id);
    expect(edited.name, 'Route E');
    expect(edited.from, customRoute.from);
    expect(edited.to, customRoute.to);
    expect(edited.departureMinutes, 500);
    expect(edited.isCustom, isTrue);
    expect(edited.observedDelaysMinutes, <int>[3, 5]);
  });
}
