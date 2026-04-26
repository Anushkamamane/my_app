import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/drive_model.dart';
import '../auth/login_screen.dart';
import '../../services/excel_export_service.dart';
import '../../services/notification_service.dart';
import 'placement_stats_screen.dart';  // ADD THIS IMPORT
import '../../services/email_service.dart';
import 'admin_applications_screen.dart';  // Add this line
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const PostDriveScreen(),
    const ManageDrivesScreen(),
    const AdminApplicationsScreen(),  // Change this
    const CalendarScreen(),
    const PlacementStatsScreen(),  // ADD THIS LINE - Stats Screen
  ];

  final List<String> _titles = [
    'Post Drive',
    'Manage Drives',
    'Applications',
    'Calendar',
    'Statistics',  // ADD THIS LINE - Title for Stats
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
        actions: [
          // Excel Download Button
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () async {
              try {
                await ExcelExportService.exportAllApplications();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Excel file downloaded! Check your documents folder')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error exporting: $e')),
                  );
                }
              }
            },
            tooltip: 'Export Applications to Excel',
          ),
          // Logout Button
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              }
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.deepPurple.shade800,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.post_add), label: 'Post'),
          BottomNavigationBarItem(icon: Icon(Icons.edit_document), label: 'Manage'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment_turned_in), label: 'Apps'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Calendar'),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'Stats'),  // ADD THIS LINE
        ],
      ),
    );
  }
}

// ... rest of your existing code (PostDriveScreen, ManageDrivesScreen, etc.)

// Post Drive Screen
class PostDriveScreen extends StatefulWidget {
  const PostDriveScreen({super.key});

  @override
  State<PostDriveScreen> createState() => _PostDriveScreenState();
}

class _PostDriveScreenState extends State<PostDriveScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyController = TextEditingController();
  final _roleController = TextEditingController();
  final _packageController = TextEditingController();
  final _eligibilityController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();
  
  DateTime? _lastDateToApply;
  DateTime? _driveDate;
  String _selectedStatus = 'active';
  bool _isPosting = false;

  final List<String> _statusOptions = ['active', 'inactive', 'upcoming', 'closed'];
  final List<String> _statusDisplay = ['Active', 'Inactive', 'Upcoming', 'Closed'];

  
Future<void> _postDrive() async {
  if (_formKey.currentState!.validate()) {
    if (_lastDateToApply == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select last date to apply')),
      );
      return;
    }
    
    if (_driveDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select drive date')),
      );
      return;
    }

    setState(() => _isPosting = true);

    try {
      final drive = DriveModel(
        companyName: _companyController.text.trim(),
        role: _roleController.text.trim(),
        package: _packageController.text.trim(),
        eligibilityCriteria: _eligibilityController.text.trim(),
        lastDateToApply: _lastDateToApply!,
        driveDate: _driveDate!,
        location: _locationController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _selectedStatus,
        createdAt: DateTime.now(),
      );

      await FirebaseFirestore.instance.collection('drives').add(drive.toMap());
      
      // Send in-app notifications
      await NotificationService.sendNotificationToAllStudents(
        '🚀 New Drive Posted!',
        '${_companyController.text.trim()} is hiring for ${_roleController.text.trim()} role. Package: ${_packageController.text.trim()} LPA. Apply before ${_lastDateToApply!.day}/${_lastDateToApply!.month}/${_lastDateToApply!.year}!',
        'drive',
      );
      
      // SEND EMAIL NOTIFICATIONS TO ALL STUDENTS
      await EmailService.notifyAllStudentsNewDrive(
        _companyController.text.trim(),
        _roleController.text.trim(),
        _packageController.text.trim(),
        '${_lastDateToApply!.day}/${_lastDateToApply!.month}/${_lastDateToApply!.year}',
      );
      
      // Clear form
      _companyController.clear();
      _roleController.clear();
      _packageController.clear();
      _eligibilityController.clear();
      _locationController.clear();
      _descriptionController.clear();
      setState(() {
        _lastDateToApply = null;
        _driveDate = null;
        _selectedStatus = 'active';
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Drive posted! Notifications sent!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isPosting = false);
    }
  }
}
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _companyController,
              decoration: const InputDecoration(
                labelText: 'Company Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
              validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _roleController,
              decoration: const InputDecoration(
                labelText: 'Role',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.work),
              ),
              validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _packageController,
              decoration: const InputDecoration(
                labelText: 'Package (LPA)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _eligibilityController,
              decoration: const InputDecoration(
                labelText: 'Eligibility Criteria',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.check_circle),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Last Date to Apply'),
              subtitle: Text(_lastDateToApply == null 
                  ? 'Select date' 
                  : '${_lastDateToApply!.day}/${_lastDateToApply!.month}/${_lastDateToApply!.year}'),
              leading: const Icon(Icons.date_range),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() => _lastDateToApply = date);
                }
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Drive Date'),
              subtitle: Text(_driveDate == null 
                  ? 'Select date' 
                  : '${_driveDate!.day}/${_driveDate!.month}/${_driveDate!.year}'),
              leading: const Icon(Icons.event),
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  setState(() => _driveDate = date);
                }
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.toggle_on),
              ),
              items: List.generate(_statusOptions.length, (index) {
                return DropdownMenuItem(
                  value: _statusOptions[index],
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _getStatusColor(_statusOptions[index]),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(_statusDisplay[index]),
                    ],
                  ),
                );
              }),
              onChanged: (value) {
                if (value != null) setState(() => _selectedStatus = value);
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isPosting ? null : _postDrive,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isPosting
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Post Drive', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active': return Colors.green;
      case 'inactive': return Colors.grey;
      case 'upcoming': return Colors.orange;
      case 'closed': return Colors.red;
      default: return Colors.grey;
    }
  }
}

// Manage Drives Screen
class ManageDrivesScreen extends StatelessWidget {
  const ManageDrivesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('drives')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final drives = snapshot.data!.docs;
        
        if (drives.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.business_center, size: 80, color: Colors.grey),
                SizedBox(height: 20),
                Text('No drives posted yet', style: TextStyle(fontSize: 18)),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: drives.length,
          itemBuilder: (context, index) {
            final doc = drives[index];
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'active';
            
            return Card(
              margin: const EdgeInsets.all(8),
              child: ExpansionTile(
                leading: Icon(Icons.business, color: _getStatusColor(status)),
                title: Text(data['companyName'] ?? ''),
                subtitle: Text('${data['role'] ?? ''} - ${data['package'] ?? ''} LPA'),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(color: _getStatusColor(status)),
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('Location', data['location'] ?? ''),
                        _buildInfoRow('Drive Date', data['driveDate']?.toString().split(' ')[0] ?? ''),
                        _buildInfoRow('Last Date', data['lastDateToApply']?.toString().split(' ')[0] ?? ''),
                        _buildInfoRow('Eligibility', data['eligibilityCriteria'] ?? ''),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: status,
                          decoration: const InputDecoration(
                            labelText: 'Update Status',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'active', child: Text('Active')),
                            DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                            DropdownMenuItem(value: 'upcoming', child: Text('Upcoming')),
                            DropdownMenuItem(value: 'closed', child: Text('Closed')),
                          ],
                          onChanged: (newStatus) async {
                            if (newStatus != null) {
                              await FirebaseFirestore.instance
                                  .collection('drives')
                                  .doc(doc.id)
                                  .update({'status': newStatus});
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Status updated to $newStatus')),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active': return Colors.green;
      case 'inactive': return Colors.grey;
      case 'upcoming': return Colors.orange;
      case 'closed': return Colors.red;
      default: return Colors.grey;
    }
  }
}

// Applications Screen
class ApplicationsScreen extends StatelessWidget {
  const ApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('applications')
          .orderBy('appliedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final applications = snapshot.data!.docs;
        
        if (applications.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.assignment_turned_in, size: 80, color: Colors.grey),
                SizedBox(height: 20),
                Text('No applications yet', style: TextStyle(fontSize: 18)),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: applications.length,
          itemBuilder: (context, index) {
            final doc = applications[index];
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';
            
            return Card(
              margin: const EdgeInsets.all(8),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: _getStatusColor(status),
                  child: Text((data['studentName'] ?? 'S')[0].toUpperCase()),
                ),
                title: Text(data['studentName'] ?? ''),
                subtitle: Text('${data['companyName'] ?? ''} - ${data['role'] ?? ''}'),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('Branch', data['branch'] ?? ''),
                        _buildInfoRow('CGPA', data['cgpa']?.toString() ?? ''),
                        _buildInfoRow('Phone', data['phone'] ?? ''),
                        _buildInfoRow('Email', data['email'] ?? ''),
                        _buildInfoRow('Resume', data['resumeLink'] ?? ''),
                        const SizedBox(height: 16),
                        if (status == 'pending')
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection('applications')
                                        .doc(doc.id)
                                        .update({'status': 'approved'});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Application approved')),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                  child: const Text('Approve'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () async {
                                    await FirebaseFirestore.instance
                                        .collection('applications')
                                        .doc(doc.id)
                                        .update({'status': 'rejected'});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Application rejected')),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                  child: const Text('Reject'),
                                ),
                              ),
                            ],
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _getStatusColor(status).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Status: ${status.toUpperCase()}',
                              style: TextStyle(
                                color: _getStatusColor(status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: Text(value)),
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
}

// Calendar Screen
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('drives')
          .orderBy('driveDate')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final drives = snapshot.data!.docs;
        
        if (drives.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.calendar_today, size: 80, color: Colors.grey),
                SizedBox(height: 20),
                Text('No drives scheduled', style: TextStyle(fontSize: 18)),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: drives.length,
          itemBuilder: (context, index) {
            final doc = drives[index];
            final data = doc.data() as Map<String, dynamic>;
            
            String driveDate = 'TBD';
            if (data['driveDate'] != null) {
              try {
                final date = DateTime.parse(data['driveDate']);
                driveDate = '${date.day}/${date.month}/${date.year}';
              } catch (e) {
                driveDate = data['driveDate'].toString().split('T')[0];
              }
            }
            
            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                leading: Icon(Icons.event, color: Colors.deepPurple),
                title: Text(data['companyName'] ?? ''),
                subtitle: Text('${data['role'] ?? ''} - ${data['package'] ?? ''} LPA'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Icon(Icons.date_range, size: 16),
                    Text(
                      driveDate,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}