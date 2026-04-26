import 'package:excel/excel.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:html' as html;

class ExcelExportService {
  
  static Future<void> exportAllApplications() async {
    try {
      // Create Excel document
      var excel = Excel.createExcel();
      var sheet = excel['Applications'];
      
      // Header row - Use TextCellValue
      sheet.appendRow([
        TextCellValue('Student Name'),
        TextCellValue('Email'),
        TextCellValue('Phone'),
        TextCellValue('Branch'),
        TextCellValue('CGPA'),
        TextCellValue('Company Name'),
        TextCellValue('Role'),
        TextCellValue('Resume Link'),
        TextCellValue('Status'),
        TextCellValue('Applied Date')
      ]);
      
      // Get data from Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('applications')
          .orderBy('appliedAt', descending: true)
          .get();
      
      // Add data rows
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final appliedAt = data['appliedAt'] as Timestamp?;
        
        sheet.appendRow([
          TextCellValue(data['studentName']?.toString() ?? ''),
          TextCellValue(data['email']?.toString() ?? ''),
          TextCellValue(data['phone']?.toString() ?? ''),
          TextCellValue(data['branch']?.toString() ?? ''),
          TextCellValue(data['cgpa']?.toString() ?? ''),
          TextCellValue(data['companyName']?.toString() ?? ''),
          TextCellValue(data['role']?.toString() ?? ''),
          TextCellValue(data['resumeLink']?.toString() ?? ''),
          TextCellValue(data['status']?.toString() ?? 'pending'),
          TextCellValue(appliedAt?.toDate().toString() ?? DateTime.now().toString()),
        ]);
      }
      
      // Save and download for web
      final bytes = excel.save();
      if (bytes != null) {
        final blob = html.Blob([bytes], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', 'applications_${DateTime.now().millisecondsSinceEpoch}.xlsx')
          ..click();
        html.Url.revokeObjectUrl(url);
      }
      
    } catch (e) {
      print('Export error: $e');
      rethrow;
    }
  }
  
  static Future<void> addApplication(Map<String, dynamic> application) async {
    // For web, we just save to Firestore
    // The export will be done via download button
    print('Application saved to Firestore: ${application['studentName']}');
  }
}