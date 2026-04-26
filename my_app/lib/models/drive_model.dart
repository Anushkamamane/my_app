class DriveModel {
  String id;
  String companyName;
  String role;
  String package;
  String eligibilityCriteria;
  DateTime lastDateToApply;
  DateTime driveDate;
  String location;
  String description;
  String status;
  DateTime createdAt;
  List<String> appliedStudents;

  DriveModel({
    this.id = '',
    required this.companyName,
    required this.role,
    required this.package,
    required this.eligibilityCriteria,
    required this.lastDateToApply,
    required this.driveDate,
    required this.location,
    required this.description,
    this.status = 'active',
    required this.createdAt,
    this.appliedStudents = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'companyName': companyName,
      'role': role,
      'package': package,
      'eligibilityCriteria': eligibilityCriteria,
      'lastDateToApply': lastDateToApply.toIso8601String(),
      'driveDate': driveDate.toIso8601String(),
      'location': location,
      'description': description,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'appliedStudents': appliedStudents,
    };
  }

  factory DriveModel.fromMap(String id, Map<String, dynamic> map) {
    return DriveModel(
      id: id,
      companyName: map['companyName'] ?? '',
      role: map['role'] ?? '',
      package: map['package'] ?? '',
      eligibilityCriteria: map['eligibilityCriteria'] ?? '',
      lastDateToApply: DateTime.parse(map['lastDateToApply']),
      driveDate: DateTime.parse(map['driveDate']),
      location: map['location'] ?? '',
      description: map['description'] ?? '',
      status: map['status'] ?? 'active',
      createdAt: DateTime.parse(map['createdAt']),
      appliedStudents: List<String>.from(map['appliedStudents'] ?? []),
    );
  }
}