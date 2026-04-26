import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:html' as html;
import '../../services/firebase_service.dart';
import '../../models/application_model.dart';
import '../../services/email_service.dart';
import '../../services/notification_service.dart';

class AdminApplicationsScreen extends StatefulWidget {
  const AdminApplicationsScreen({super.key});

  @override
  State<AdminApplicationsScreen> createState() => _AdminApplicationsScreenState();
}

class _AdminApplicationsScreenState extends State<AdminApplicationsScreen> {
  String _filterStatus = 'all';
  String? _filterCompany;

  // Safe date formatter
  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown';
    try {
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'Invalid date';
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ApplicationModel>>(
      stream: FirebaseService.getAllApplications(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 60, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        
        var applications = snapshot.data!;
        
        // Apply filters
        if (_filterStatus != 'all') {
          applications = applications.where((app) => app.status == _filterStatus).toList();
        }
        if (_filterCompany != null) {
          applications = applications.where((app) => app.companyName == _filterCompany).toList();
        }
        
        if (applications.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.assignment_turned_in, size: 80, color: Colors.grey),
                SizedBox(height: 20),
                Text('No applications found', style: TextStyle(fontSize: 18)),
              ],
            ),
          );
        }
        
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _filterStatus,
                      decoration: const InputDecoration(
                        labelText: 'Filter by Status',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('All')),
                        DropdownMenuItem(value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(value: 'approved', child: Text('Approved')),
                        DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                      ],
                      onChanged: (value) {
                        setState(() => _filterStatus = value!);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _filterCompany,
                      decoration: const InputDecoration(
                        labelText: 'Filter by Company',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('All')),
                        ...applications.map((app) => app.companyName).toSet().map((company) {
                          return DropdownMenuItem(value: company, child: Text(company));
                        }),
                      ],
                      onChanged: (value) {
                        setState(() => _filterCompany = value);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: applications.length,
                itemBuilder: (context, index) {
                  final app = applications[index];
                  return Card(
                    margin: const EdgeInsets.all(8),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: _getStatusColor(app.status),
                        child: Text(app.studentName.isNotEmpty ? app.studentName[0].toUpperCase() : '?'),
                      ),
                      title: Text(app.studentName),
                      subtitle: Text('${app.companyName} - ${app.role}'),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoRow('Branch', app.branch),
                              _buildInfoRow('CGPA', app.cgpa.toString()),
                              _buildInfoRow('Phone', app.phone),
                              _buildInfoRow('Email', app.email),
                              _buildInfoRow('Resume', app.resumeLink),
                              _buildInfoRow('Applied', _formatDate(app.appliedAt)), // Fixed here
                              const SizedBox(height: 16),
                              
                              // View Resume Button
                              if (app.resumeLink.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: ElevatedButton.icon(
                                    onPressed: () => _viewResume(app.resumeLink, app.studentName),
                                    icon: const Icon(Icons.picture_as_pdf),
                                    label: const Text('View Resume'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.orange,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ),
                              
                              Row(
                                children: [
                                  if (app.status == 'pending') ...[
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _approveApplication(
                                          app.id,
                                          app.studentId,
                                          app.studentName,
                                          app.companyName,
                                          app.role,
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                        ),
                                        child: const Text('Approve'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => _showRejectDialog(
                                          app.id,
                                          app.studentId,
                                          app.studentName,
                                          app.companyName,
                                          app.role,
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                        ),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                  ] else
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(app.status).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Status: ${app.status.toUpperCase()}',
                                        style: TextStyle(
                                          color: _getStatusColor(app.status),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (app.adminRemarks != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text('Remarks: ${app.adminRemarks}',
                                      style: const TextStyle(fontStyle: FontStyle.italic)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: Text(value.isEmpty ? 'Not provided' : value)),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'approved': return Colors.green;
      case 'rejected': return Colors.red;
      default: return Colors.grey;
    }
  }

  // View Resume Function
  void _viewResume(String resumeUrl, String studentName) {
    if (resumeUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No resume uploaded by this student')),
      );
      return;
    }
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$studentName\'s Resume'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.description, size: 50, color: Colors.blue),
            const SizedBox(height: 16),
            Text('Resume Link: ${resumeUrl.length > 50 ? resumeUrl.substring(0, 50) + '...' : resumeUrl}'),
            const SizedBox(height: 16),
            const Text('Click "View" to open the resume in a new tab.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              html.window.open(resumeUrl, '_blank');
              Navigator.pop(context);
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('View Resume'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // Approve Application
  Future<void> _approveApplication(
    String appId,
    String studentId,
    String studentName,
    String companyName,
    String role,
  ) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Processing...'),
          ],
        ),
      ),
    );
    
    try {
      // Update status in Firestore
      await FirebaseService.updateApplicationStatus(appId, 'approved');
      
      // Send in-app notification
      await NotificationService.sendNotificationToUser(
        studentId,
        '✅ Application Approved!',
        'Your application for $companyName ($role) has been approved. The recruitment team will contact you soon.',
        'application',
      );
      
      // Send email notification
      await EmailService.notifyApplicationStatus(
        studentId,
        companyName,
        role,
        'approved',
        null,
      );
      
      // Close loading dialog
      if (mounted) Navigator.pop(context);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Application approved! Email sent to $studentName'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Show Reject Dialog with Remarks
  Future<void> _showRejectDialog(
    String appId,
    String studentId,
    String studentName,
    String companyName,
    String role,
  ) async {
    final remarksController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Application'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Please provide a reason for rejection:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: remarksController,
              decoration: const InputDecoration(
                hintText: 'Enter reason...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (remarksController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide a reason for rejection')),
                );
                return;
              }
              
              Navigator.pop(context); // Close dialog
              
              // Show loading
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const AlertDialog(
                  content: Row(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(width: 16),
                      Text('Processing...'),
                    ],
                  ),
                ),
              );
              
              try {
                // Update status in Firestore
                await FirebaseService.updateApplicationStatus(
                  appId, 
                  'rejected',
                  remarks: remarksController.text.trim(),
                );
                
                // Send in-app notification
                await NotificationService.sendNotificationToUser(
                  studentId,
                  '❌ Application Rejected',
                  'Your application for $companyName ($role) has been rejected. Reason: ${remarksController.text.trim()}',
                  'application',
                );
                
                // Send email notification
                await EmailService.notifyApplicationStatus(
                  studentId,
                  companyName,
                  role,
                  'rejected',
                  remarksController.text.trim(),
                );
                
                if (mounted) Navigator.pop(context); // Close loading
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('❌ Application rejected! Email sent to $studentName'),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) Navigator.pop(context);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}