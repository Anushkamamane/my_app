import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Send notification to a specific user
  static Future<void> sendNotificationToUser(String userId, String title, String message, String type) async {
    try {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': Timestamp.now(),
      });
    } catch (e) {
      print('Error sending notification: $e');
    }
  }
  
  // Send notification to all students
  static Future<void> sendNotificationToAllStudents(String title, String message, String type) async {
    try {
      // Get all student users
      final students = await _firestore.collection('users').where('role', isEqualTo: 'student').get();
      
      // Create batch notifications
      final batch = _firestore.batch();
      for (var student in students.docs) {
        final notificationRef = _firestore.collection('notifications').doc();
        batch.set(notificationRef, {
          'userId': student.id,
          'title': title,
          'message': message,
          'type': type,
          'isRead': false,
          'createdAt': Timestamp.now(),
        });
      }
      await batch.commit();
      print('Sent ${students.docs.length} notifications');
    } catch (e) {
      print('Error sending bulk notifications: $e');
    }
  }
  
  // Get unread notification count for a user
  static Stream<int> getUnreadNotificationCount(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }
  
  // Get all notifications for a user
  static Stream<QuerySnapshot> getUserNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
  
  // Mark notification as read
  static Future<void> markAsRead(String notificationId) async {
    await _firestore.collection('notifications').doc(notificationId).update({
      'isRead': true,
    });
  }
  
  // Mark all notifications as read
  static Future<void> markAllAsRead(String userId) async {
    final notifications = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();
    
    final batch = _firestore.batch();
    for (var doc in notifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }
}