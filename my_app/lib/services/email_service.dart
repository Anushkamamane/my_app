import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class EmailService {
  // EmailJS Credentials - Get from https://www.emailjs.com/
  static const String _publicKey = 'U0MkEOymv_PJxkpB3';     // From Account → API Keys
  static const String _serviceId = 'service_70plpbs';             // From Email Services
  static const String _templateId = 'template_y8japzu';           // From Email Templates
  
  static Future<bool> sendEmail({
    required String toEmail,
    required String toName,
    required String subject,
    required String message,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('https://api.emailjs.com/api/v1.0/email/send'),
        headers: {
          'Content-Type': 'application/json',
          'Origin': 'https://myapp-2c11b.web.app',
        },
        body: json.encode({
          'service_id': _serviceId,
          'template_id': _templateId,
          'user_id': _publicKey,
          'template_params': {
            'to_email': toEmail,
            'to_name': toName,
            'subject': subject,
            'message': message,
          },
        }),
      );
      
      print('📧 EmailJS Response: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        print('✅ Email sent to $toEmail');
        return true;
      } else {
        print('❌ Email failed: ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Email error: $e');
      return false;
    }
  }
  
  // Send to all students
  static Future<void> notifyAllStudentsNewDrive(
    String companyName, 
    String role, 
    String package,
    String lastDate
  ) async {
    try {
      final students = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'student')
          .get();
      
      print('📧 Sending emails to ${students.docs.length} students...');
      
      int successCount = 0;
      for (var student in students.docs) {
        final studentName = student.data()['name'] ?? 'Student';
        final studentEmail = student.data()['email'];
        
        if (studentEmail == null || studentEmail.isEmpty) continue;
        
        final message = '''
🚀 New Placement Opportunity!

Company: $companyName
Role: $role
Package: $package LPA
Last Date to Apply: $lastDate

Login to the placement portal to apply now before the deadline!

Best regards,
Training & Placement Cell
Cummins College
        ''';
        
        final success = await sendEmail(
          toEmail: studentEmail,
          toName: studentName,
          subject: '🚀 New Drive Posted: $companyName',
          message: message,
        );
        
        if (success) successCount++;
        await Future.delayed(const Duration(milliseconds: 500)); // Rate limit
      }
      
      print('✅ Emails sent: $successCount/${students.docs.length}');
      
    } catch (e) {
      print('❌ Error sending emails: $e');
    }
  }
  
  // Send to single student
  static Future<void> notifyApplicationStatus(
    String studentId,
    String companyName,
    String role,
    String status,
    String? remarks
  ) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(studentId)
          .get();
      
      final studentName = userDoc.data()?['name'] ?? 'Student';
      final studentEmail = userDoc.data()?['email'];
      
      if (studentEmail == null || studentEmail.isEmpty) return;
      
      final statusEmoji = status == 'approved' ? '✅' : '❌';
      final statusText = status == 'approved' ? 'APPROVED' : 'REJECTED';
      
      String message = '''
$statusEmoji Application Status Update

Company: $companyName
Role: $role
Status: $statusText

${status == 'approved' 
  ? 'Congratulations! Your application has been shortlisted. The recruitment team will contact you soon.'
  : 'We regret to inform you that your application was not selected. Many more opportunities are coming!'}

${remarks != null ? 'Remarks: $remarks' : ''}

Best regards,
Training & Placement Cell
Cummins College
      ''';
      
      await sendEmail(
        toEmail: studentEmail,
        toName: studentName,
        subject: '$statusEmoji Application Status - $companyName',
        message: message,
      );
      
      print('✅ Status email sent to $studentName');
      
    } catch (e) {
      print('❌ Error sending status email: $e');
    }
  }
  
  // Welcome email
  static Future<void> sendWelcomeEmail(String studentId) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(studentId)
          .get();
      
      final studentName = userDoc.data()?['name'] ?? 'Student';
      final studentEmail = userDoc.data()?['email'];
      
      if (studentEmail == null || studentEmail.isEmpty) return;
      
      final message = '''
🎓 Welcome to Placement Management System!

Dear $studentName,

Your account has been successfully created. You can now:

📌 View and apply for placement drives
📄 Upload your resume
📊 Track your application status
💬 Ask questions in the Q&A forum

Get started by logging into your dashboard and completing your profile.

Best regards,
Training & Placement Cell
Cummins College
      ''';
      
      await sendEmail(
        toEmail: studentEmail,
        toName: studentName,
        subject: '🎓 Welcome to Placement Portal',
        message: message,
      );
      
      print('✅ Welcome email sent to $studentName');
      
    } catch (e) {
      print('❌ Error sending welcome email: $e');
    }
  }
}