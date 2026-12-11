import '../../../core/app_localization.dart';

/// A bus the transport office manages.
///
/// Records are added by the office itself — the app never bundles real
/// buses, so the list starts empty and stays on this device (see
/// [AdminRepository]). [routeId] is null when the bus is not assigned to
/// any route yet; [routeName] is kept alongside it for display so the
/// dashboard does not need a route lookup per row.
class AdminBus {
  const AdminBus({
    required this.id,
    required this.plateNumber,
    required this.capacity,
    this.routeId,
    this.routeName,
    this.isActive = true,
  });

  /// Repository-assigned id, e.g. "BUS-483920" (see
  /// [AdminRepository.nextId]).
  final String id;

  /// Registration plate, as typed by the office (e.g. "LEA-24-1234").
  final String plateNumber;

  /// Number of seats on the bus. Must be greater than zero.
  final int capacity;

  /// Id of the route this bus runs, if any.
  final String? routeId;

  /// Name of the route this bus runs, if any.
  final String? routeName;

  /// False when the bus is out of service. Inactive buses are still
  /// listed, so the office keeps the record.
  final bool isActive;

  /// "Active" or "Inactive", for the dashboard chip — in the app's
  /// current language.
  String get statusLabel {
    final l10n = AppLocalizations.current;
    return isActive ? l10n.busStatusActive : l10n.busStatusInactive;
  }

  AdminBus copyWith({
    String? id,
    String? plateNumber,
    int? capacity,
    String? routeId,
    String? routeName,
    bool? isActive,
  }) {
    return AdminBus(
      id: id ?? this.id,
      plateNumber: plateNumber ?? this.plateNumber,
      capacity: capacity ?? this.capacity,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'plateNumber': plateNumber,
      'capacity': capacity,
      'routeId': routeId,
      'routeName': routeName,
      'isActive': isActive,
    };
  }

  factory AdminBus.fromJson(Map<String, dynamic> json) {
    return AdminBus(
      id: json['id'] as String,
      plateNumber: json['plateNumber'] as String,
      capacity: json['capacity'] as int,
      routeId: json['routeId'] as String?,
      routeName: json['routeName'] as String?,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}
