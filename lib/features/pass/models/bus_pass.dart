import '../../../core/app_localization.dart';

/// A semester bus pass: the student's fee record and digital pass in one.
///
/// The pass lives entirely on the phone, like the offline ticket: the
/// student sets it up once (name, student id, route, semester, fee), pays
/// the semester fee — the amount is entered by the student and defaults to
/// the sample fee below, because the university sets the real fee — and the
/// pass becomes active for one semester ([semesterLengthDays]) from the
/// payment date. The QR code on the pass screen encodes only the pass
/// serial, no personal data, so a conductor can check it with no network.
///
/// No backend is involved: paying the fee here records the payment on this
/// device. A transport office confirming real payments against its own
/// records is roadmap.
class BusPass {
  const BusPass({
    required this.serial,
    required this.studentName,
    required this.studentId,
    required this.routeId,
    required this.routeName,
    required this.semesterLabel,
    required this.feeAmountPkr,
    this.feePaid = false,
    this.paidAt,
    this.paidVia,
    this.validFrom,
    this.validUntil,
  });

  /// Unique pass serial, encoded in the pass QR code (e.g. "SRP-483920").
  final String serial;
  final String studentName;
  final String studentId;
  final String routeId;
  final String routeName;

  /// E.g. "Fall 2026" — typed by the student when setting the pass up.
  final String semesterLabel;

  /// Semester fee in PKR, as entered by the student. The sample default is
  /// [sampleFeePkr]; the university sets the real fee.
  final int feeAmountPkr;

  /// True once the fee has been recorded as paid on this device.
  final bool feePaid;

  /// When the fee was recorded as paid, if it was.
  final DateTime? paidAt;

  /// How the fee was paid (e.g. "JazzCash"), if it was.
  final String? paidVia;

  /// First day the pass is valid — the payment date.
  final DateTime? validFrom;

  /// Last day the pass is valid — one semester after the payment date.
  final DateTime? validUntil;

  /// One semester of validity after the fee is paid.
  static const int semesterLengthDays = 180;

  /// Sample semester fee shown in the setup form. It is only a starting
  /// value — the student edits it to the fee their university charges.
  static const int sampleFeePkr = 12000;

  /// Payment methods a student can pick from when recording a payment —
  /// in the app's current language. JazzCash and EasyPaisa are proper
  /// names and stay the same in Urdu.
  static List<String> get paymentMethods {
    return AppLocalizations.current.paymentMethods;
  }

  /// "Fall 2026" for August–December, "Summer 2026" for June–July,
  /// "Spring 2026" for January–May — "خزاں 2026" / "گرمیاں 2026" /
  /// "بہار 2026" in Urdu.
  static String defaultSemesterLabel(DateTime date) {
    return AppLocalizations.current.defaultSemesterLabel(date);
  }

  /// True while the fee is paid and today is inside the validity window.
  bool get isActive {
    if (!feePaid || validFrom == null || validUntil == null) return false;
    final now = DateTime.now();
    return !now.isBefore(validFrom!) && !now.isAfter(validUntil!);
  }

  /// True once the validity window has passed (fee was paid).
  bool get isExpired {
    return feePaid && validUntil != null && DateTime.now().isAfter(validUntil!);
  }

  /// Whole days left before the pass expires; 0 when it is not active.
  int get daysLeft {
    if (!isActive || validUntil == null) return 0;
    return validUntil!.difference(DateTime.now()).inDays;
  }

  /// "Active", "Fee unpaid", "Expired", or "Paid" (paid but not yet valid)
  /// — in the app's current language.
  String get statusLabel {
    final l10n = AppLocalizations.current;
    if (isActive) return l10n.passStatusActive;
    if (isExpired) return l10n.passStatusExpired;
    if (feePaid) return l10n.passStatusPaid;
    return l10n.passStatusFeeUnpaid;
  }

  static String _dayLabel(DateTime date) {
    return AppLocalizations.current.dateLabel(date);
  }

  String get validFromLabel {
    return validFrom == null ? '—' : _dayLabel(validFrom!);
  }

  String get validUntilLabel {
    return validUntil == null ? '—' : _dayLabel(validUntil!);
  }

  String get validRangeLabel {
    if (validFrom == null || validUntil == null) {
      return AppLocalizations.current.notValidYet;
    }
    return '$validFromLabel – $validUntilLabel';
  }

  String get paidAtLabel {
    return paidAt == null ? '—' : _dayLabel(paidAt!);
  }

  /// Returns a copy with the fee recorded as paid on [paidAt], valid for
  /// one semester from that day.
  BusPass recordPayment({
    required int amount,
    required String method,
    required DateTime paidAt,
  }) {
    final from = DateTime(paidAt.year, paidAt.month, paidAt.day);
    return copyWith(
      feeAmountPkr: amount,
      feePaid: true,
      paidAt: paidAt,
      paidVia: method,
      validFrom: from,
      validUntil: from.add(const Duration(days: semesterLengthDays)),
    );
  }

  BusPass copyWith({
    String? serial,
    String? studentName,
    String? studentId,
    String? routeId,
    String? routeName,
    String? semesterLabel,
    int? feeAmountPkr,
    bool? feePaid,
    DateTime? paidAt,
    String? paidVia,
    DateTime? validFrom,
    DateTime? validUntil,
  }) {
    return BusPass(
      serial: serial ?? this.serial,
      studentName: studentName ?? this.studentName,
      studentId: studentId ?? this.studentId,
      routeId: routeId ?? this.routeId,
      routeName: routeName ?? this.routeName,
      semesterLabel: semesterLabel ?? this.semesterLabel,
      feeAmountPkr: feeAmountPkr ?? this.feeAmountPkr,
      feePaid: feePaid ?? this.feePaid,
      paidAt: paidAt ?? this.paidAt,
      paidVia: paidVia ?? this.paidVia,
      validFrom: validFrom ?? this.validFrom,
      validUntil: validUntil ?? this.validUntil,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'serial': serial,
      'studentName': studentName,
      'studentId': studentId,
      'routeId': routeId,
      'routeName': routeName,
      'semesterLabel': semesterLabel,
      'feeAmountPkr': feeAmountPkr,
      'feePaid': feePaid,
      'paidAt': paidAt?.toIso8601String(),
      'paidVia': paidVia,
      'validFrom': validFrom?.toIso8601String(),
      'validUntil': validUntil?.toIso8601String(),
    };
  }

  factory BusPass.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(Object? value) {
      if (value is! String) return null;
      return DateTime.tryParse(value);
    }

    return BusPass(
      serial: json['serial'] as String,
      studentName: json['studentName'] as String,
      studentId: json['studentId'] as String,
      routeId: json['routeId'] as String,
      routeName: json['routeName'] as String,
      semesterLabel: json['semesterLabel'] as String,
      feeAmountPkr: json['feeAmountPkr'] as int,
      feePaid: json['feePaid'] as bool? ?? false,
      paidAt: parseDate(json['paidAt']),
      paidVia: json['paidVia'] as String?,
      validFrom: parseDate(json['validFrom']),
      validUntil: parseDate(json['validUntil']),
    );
  }
}
