/// A driver the transport office manages.
///
/// Records are added by the office itself — the app never bundles real
/// drivers, so the list starts empty and stays on this device (see
/// [AdminRepository]). [assignedBusId] is null when the driver is not
/// assigned to a bus yet; [assignedBusPlate] is kept alongside it for
/// display so the dashboard does not need a bus lookup per row.
class AdminDriver {
  const AdminDriver({
    required this.id,
    required this.name,
    required this.phone,
    required this.licenceNo,
    this.assignedBusId,
    this.assignedBusPlate,
  });

  /// Repository-assigned id, e.g. "DRV-483920" (see
  /// [AdminRepository.nextId]).
  final String id;

  /// Driver's full name, as typed by the office.
  final String name;

  /// Contact number, as typed by the office.
  final String phone;

  /// Driving licence number, as typed by the office.
  final String licenceNo;

  /// Id of the bus this driver is assigned to, if any.
  final String? assignedBusId;

  /// Plate of the bus this driver is assigned to, if any.
  final String? assignedBusPlate;

  AdminDriver copyWith({
    String? id,
    String? name,
    String? phone,
    String? licenceNo,
    String? assignedBusId,
    String? assignedBusPlate,
  }) {
    return AdminDriver(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      licenceNo: licenceNo ?? this.licenceNo,
      assignedBusId: assignedBusId ?? this.assignedBusId,
      assignedBusPlate: assignedBusPlate ?? this.assignedBusPlate,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'phone': phone,
      'licenceNo': licenceNo,
      'assignedBusId': assignedBusId,
      'assignedBusPlate': assignedBusPlate,
    };
  }

  factory AdminDriver.fromJson(Map<String, dynamic> json) {
    return AdminDriver(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String,
      licenceNo: json['licenceNo'] as String,
      assignedBusId: json['assignedBusId'] as String?,
      assignedBusPlate: json['assignedBusPlate'] as String?,
    );
  }
}
