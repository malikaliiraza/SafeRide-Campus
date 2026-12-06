/// One SOS emergency alert, recorded on this device ([SosRepository]).
///
/// The student taps the big SOS button, picks a reason, and the alert is
/// stored with the time it was raised and the phone's GPS position at that
/// moment — when GPS is unavailable the alert still goes out, with
/// [locationLabel] saying so honestly instead of inventing a position.
///
/// Only one alert can be active at a time: raising another SOS while one
/// is active returns the existing alert. An active alert is ended by
/// resolving it (help arrived) or cancelling it (false alarm), and the
/// full history stays on the device.
///
/// The alert is recorded on this device and shown as a local notification
/// here. Sending it to the university or a parent's own phone needs a
/// backend — that is roadmap, and nothing here pretends otherwise.
enum SosReason { accident, breakdown, medical, harassment, other }

extension SosReasonLabel on SosReason {
  String get label {
    switch (this) {
      case SosReason.accident:
        return 'Accident';
      case SosReason.breakdown:
        return 'Bus breakdown';
      case SosReason.medical:
        return 'Medical';
      case SosReason.harassment:
        return 'Harassment';
      case SosReason.other:
        return 'Other';
    }
  }
}

enum SosStatus { active, resolved, cancelled }

extension SosStatusLabel on SosStatus {
  String get label {
    switch (this) {
      case SosStatus.active:
        return 'Active';
      case SosStatus.resolved:
        return 'Resolved';
      case SosStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class SosAlert {
  const SosAlert({
    required this.id,
    this.studentName = 'Student',
    this.routeId,
    this.routeName,
    required this.reason,
    this.note,
    this.latitude,
    this.longitude,
    this.accuracy,
    required this.triggeredAt,
    this.status = SosStatus.active,
    this.resolvedAt,
  });

  /// Repository-assigned id, e.g. "SOS-483920" (see
  /// [SosRepository.nextId]).
  final String id;

  /// The name entered when the alert was raised; "Student" when none was
  /// given, so the alert is still readable.
  final String studentName;

  /// Id of the route the student was on, when one was picked.
  final String? routeId;

  /// Name of the route the student was on, when one was picked.
  final String? routeName;

  /// Why the student raised the SOS.
  final SosReason reason;

  /// Optional free-text detail added when the alert was raised.
  final String? note;

  /// GPS position captured when the alert was raised; null when GPS was
  /// unavailable — the alert still goes out without it.
  final double? latitude;
  final double? longitude;

  /// GPS accuracy in metres at capture time, when reported.
  final double? accuracy;

  /// When the SOS was raised.
  final DateTime triggeredAt;

  /// Whether the alert is still open, resolved, or cancelled.
  final SosStatus status;

  /// When the alert was resolved or cancelled; null while it is active.
  final DateTime? resolvedAt;

  /// "Lat 31.5204, Lon 74.3587 (±12 m)" when a position was captured,
  /// "Location unavailable" when GPS failed — never an invented position.
  String get locationLabel {
    final lat = latitude;
    final lon = longitude;
    if (lat == null || lon == null) return 'Location unavailable';
    final position =
        'Lat ${lat.toStringAsFixed(4)}, Lon ${lon.toStringAsFixed(4)}';
    final acc = accuracy;
    if (acc == null) return position;
    return '$position (±${acc.toStringAsFixed(0)} m)';
  }

  SosAlert copyWith({
    String? id,
    String? studentName,
    String? routeId,
    String? routeName,
    SosReason? reason,
    String? note,
    double? latitude,
    double? longitude,
    double? accuracy,
    DateTime? triggeredAt,
    SosStatus? status,
    DateTime? resolvedAt,
  }) {
    return SosAlert(
      id: id ?? this.id,
      studentName: studentName ?? this.studentName,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      reason: reason ?? this.reason,
      note: note ?? this.note,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      triggeredAt: triggeredAt ?? this.triggeredAt,
      status: status ?? this.status,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'studentName': studentName,
      'routeId': routeId,
      'routeName': routeName,
      'reason': reason.name,
      'note': note,
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'triggeredAt': triggeredAt.toIso8601String(),
      'status': status.name,
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  /// Throws on a missing or malformed field, so the repository can skip
  /// a corrupt stored entry instead of crashing.
  factory SosAlert.fromJson(Map<String, dynamic> json) {
    return SosAlert(
      id: json['id'] as String,
      studentName: json['studentName'] as String? ?? 'Student',
      routeId: json['routeId'] as String?,
      routeName: json['routeName'] as String?,
      reason: SosReason.values.firstWhere(
        (reason) => reason.name == json['reason'] as String,
      ),
      note: json['note'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      triggeredAt: DateTime.parse(json['triggeredAt'] as String),
      status: SosStatus.values.firstWhere(
        (status) => status.name == json['status'] as String,
      ),
      resolvedAt: json['resolvedAt'] == null
          ? null
          : DateTime.parse(json['resolvedAt'] as String),
    );
  }
}
