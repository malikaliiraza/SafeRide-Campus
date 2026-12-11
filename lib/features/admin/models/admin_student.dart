import '../../../core/app_localization.dart';

/// A student registered with the transport office.
///
/// Records are added by the office itself — the app never bundles real
/// students, so the list starts empty and stays on this device (see
/// [AdminRepository]). [feePaid] records whether the office has marked
/// this student's semester bus fee as paid; it is not a payment — the
/// student pays the university first and the office records it here.
class AdminStudent {
  const AdminStudent({
    required this.id,
    required this.name,
    required this.studentId,
    required this.routeId,
    required this.routeName,
    this.phone = '',
    this.feePaid = false,
    this.passSerial = '',
  });

  /// Repository-assigned id, e.g. "STU-483920" (see
  /// [AdminRepository.nextId]).
  final String id;

  /// Student's full name, as typed by the office.
  final String name;

  /// Student id, e.g. the CMS number (e.g. "F24-BSSE-0068").
  final String studentId;

  /// Id of the route this student rides.
  final String routeId;

  /// Name of the route this student rides.
  final String routeName;

  /// Contact number, as typed by the office. May be empty.
  final String phone;

  /// True once the office has recorded this student's semester fee as paid.
  final bool feePaid;

  /// The serial of the student's digital bus pass (e.g. "SRP-483920"), as
  /// typed by the office. Empty when the office has not recorded one — the
  /// driver can then only match the student by student ID, not by scanning
  /// the pass QR, which encodes this serial.
  final String passSerial;

  /// "Paid" or "Unpaid", for the dashboard chip — in the app's current
  /// language.
  String get feeLabel {
    final l10n = AppLocalizations.current;
    return feePaid ? l10n.feePaid : l10n.feeUnpaidLabel;
  }

  AdminStudent copyWith({
    String? id,
    String? name,
    String? studentId,
    String? routeId,
    String? routeName,
    String? phone,
    bool? feePaid,
    String? passSerial,
  }) {
    return AdminStudent(
      id: id ?? this.id,
      name: name ?? this.name,
      studentId: studentId ?? this.studentId,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      phone: phone ?? this.phone,
      feePaid: feePaid ?? this.feePaid,
      passSerial: passSerial ?? this.passSerial,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'studentId': studentId,
      'routeId': routeId,
      'routeName': routeName,
      'phone': phone,
      'feePaid': feePaid,
      'passSerial': passSerial,
    };
  }

  factory AdminStudent.fromJson(Map<String, dynamic> json) {
    return AdminStudent(
      id: json['id'] as String,
      name: json['name'] as String,
      studentId: json['studentId'] as String,
      routeId: json['routeId'] as String,
      routeName: json['routeName'] as String,
      phone: json['phone'] as String? ?? '',
      feePaid: json['feePaid'] as bool? ?? false,
      passSerial: json['passSerial'] as String? ?? '',
    );
  }
}
