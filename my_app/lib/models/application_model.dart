import 'package:cloud_firestore/cloud_firestore.dart';

class ApplicationModel {
  String id;
  String studentId;
  String studentName;
  String driveId;
  String companyName;
  String role;
  String branch;
  double cgpa;
  String resumeLink;
  String phone;
  String email;
  String status;
  DateTime appliedAt;
  String? adminRemarks;

  ApplicationModel({
    this.id = '',
    required this.studentId,
    required this.studentName,
    required this.driveId,
    required this.companyName,
    required this.role,
    required this.branch,
    required this.cgpa,
    required this.resumeLink,
    required this.phone,
    required this.email,
    this.status = 'pending',
    required this.appliedAt,
    this.adminRemarks,
  });

  // Convert ApplicationModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'studentName': studentName,
      'driveId': driveId,
      'companyName': companyName,
      'role': role,
      'branch': branch,
      'cgpa': cgpa,
      'resumeLink': resumeLink,
      'phone': phone,
      'email': email,
      'status': status,
      'appliedAt': Timestamp.fromDate(appliedAt),
      'adminRemarks': adminRemarks,
    };
  }

  // Create ApplicationModel from Firestore document
  factory ApplicationModel.fromMap(String id, Map<String, dynamic> map) {
    return ApplicationModel(
      id: id,
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      driveId: map['driveId'] ?? '',
      companyName: map['companyName'] ?? '',
      role: map['role'] ?? '',
      branch: map['branch'] ?? '',
      cgpa: (map['cgpa'] ?? 0.0).toDouble(),
      resumeLink: map['resumeLink'] ?? '',
      phone: map['phone'] ?? '',
      email: map['email'] ?? '',
      status: map['status'] ?? 'pending',
      appliedAt: map['appliedAt'] != null 
          ? (map['appliedAt'] as Timestamp).toDate() 
          : DateTime.now(),
      adminRemarks: map['adminRemarks'],
    );
  }

  // Create from JSON (for debugging)
  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    return ApplicationModel(
      id: json['id'] ?? '',
      studentId: json['studentId'] ?? '',
      studentName: json['studentName'] ?? '',
      driveId: json['driveId'] ?? '',
      companyName: json['companyName'] ?? '',
      role: json['role'] ?? '',
      branch: json['branch'] ?? '',
      cgpa: (json['cgpa'] ?? 0.0).toDouble(),
      resumeLink: json['resumeLink'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      status: json['status'] ?? 'pending',
      appliedAt: DateTime.parse(json['appliedAt'] ?? DateTime.now().toIso8601String()),
      adminRemarks: json['adminRemarks'],
    );
  }

  // Convert to JSON (for debugging)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'studentId': studentId,
      'studentName': studentName,
      'driveId': driveId,
      'companyName': companyName,
      'role': role,
      'branch': branch,
      'cgpa': cgpa,
      'resumeLink': resumeLink,
      'phone': phone,
      'email': email,
      'status': status,
      'appliedAt': appliedAt.toIso8601String(),
      'adminRemarks': adminRemarks,
    };
  }
}