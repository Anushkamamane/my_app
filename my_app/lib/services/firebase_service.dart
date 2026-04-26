import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/drive_model.dart';
import '../models/application_model.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Drive Operations
  static Future<String> addDrive(DriveModel drive) async {
    try {
      DocumentReference docRef = await _firestore.collection('drives').add(drive.toMap());
      await docRef.update({'id': docRef.id});
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add drive: $e');
    }
  }

  static Stream<List<DriveModel>> getActiveDrives() {
    return _firestore
        .collection('drives')
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => DriveModel.fromMap(doc.id, doc.data())).toList();
    });
  }

  static Stream<List<DriveModel>> getAllDrives() {
    return _firestore
        .collection('drives')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => DriveModel.fromMap(doc.id, doc.data())).toList();
    });
  }

  static Future<void> updateDriveStatus(String driveId, String status) async {
    await _firestore.collection('drives').doc(driveId).update({'status': status});
  }

  // Application Operations
  static Future<void> addApplication(ApplicationModel application) async {
    try {
      DocumentReference docRef = await _firestore.collection('applications').add(application.toMap());
      await docRef.update({'id': docRef.id});
      
      // Update drive's applied students list
      await _firestore.collection('drives').doc(application.driveId).update({
        'appliedStudents': FieldValue.arrayUnion([application.studentId])
      });
    } catch (e) {
      throw Exception('Failed to add application: $e');
    }
  }

  static Stream<List<ApplicationModel>> getApplicationsForDrive(String driveId) {
    return _firestore
        .collection('applications')
        .where('driveId', isEqualTo: driveId)
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ApplicationModel.fromMap(doc.id, doc.data())).toList();
    });
  }

  static Stream<List<ApplicationModel>> getStudentApplications(String studentId) {
    return _firestore
        .collection('applications')
        .where('studentId', isEqualTo: studentId)
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ApplicationModel.fromMap(doc.id, doc.data())).toList();
    });
  }

  static Stream<List<ApplicationModel>> getAllApplications() {
    return _firestore
        .collection('applications')
        .orderBy('appliedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ApplicationModel.fromMap(doc.id, doc.data())).toList();
    });
  }

  static Future<void> updateApplicationStatus(String applicationId, String status, {String? remarks}) async {
    Map<String, dynamic> data = {'status': status};
    if (remarks != null) {
      data['adminRemarks'] = remarks;
    }
    await _firestore.collection('applications').doc(applicationId).update(data);
  }

  // Check if student already applied
  static Future<bool> hasApplied(String studentId, String driveId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('applications')
        .where('studentId', isEqualTo: studentId)
        .where('driveId', isEqualTo: driveId)
        .get();
    return snapshot.docs.isNotEmpty;
  }
}