import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_service.dart';
import '../../models/application_model.dart';

class StudentCalendarScreen extends StatelessWidget {
  const StudentCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    
    if (currentUser == null) {
      return const Center(child: Text('Please login to view calendar'));
    }
    
    return StreamBuilder<List<ApplicationModel>>(
      stream: FirebaseService.getStudentApplications(currentUser.uid),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final applications = snapshot.data!;
        
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'My Applications', icon: Icon(Icons.assignment)),
                  Tab(text: 'Upcoming Drives', icon: Icon(Icons.event)),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // My Applications
                    ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: applications.length,
                      itemBuilder: (context, index) {
                        final app = applications[index];
                        return Card(
                          margin: const EdgeInsets.all(8),
                          child: ListTile(
                            leading: Icon(Icons.check_circle, color: _getStatusColor(app.status)),
                            title: Text(app.companyName),
                            subtitle: Text('${app.role} - Status: ${app.status}'),
                            trailing: Text('Applied: ${app.appliedAt.day}/${app.appliedAt.month}'),
                          ),
                        );
                      },
                    ),
                    // Upcoming Drives
                    StreamBuilder<List<DriveModel>>(
                      stream: FirebaseService.getActiveDrives(),
                      builder: (context, driveSnapshot) {
                        if (!driveSnapshot.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        
                        final upcomingDrives = driveSnapshot.data!
                            .where((d) => d.driveDate.isAfter(DateTime.now()))
                            .toList();
                        
                        if (upcomingDrives.isEmpty) {
                          return const Center(child: Text('No upcoming drives'));
                        }
                        
                        return ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: upcomingDrives.length,
                          itemBuilder: (context, index) {
                            final drive = upcomingDrives[index];
                            return Card(
                              margin: const EdgeInsets.all(8),
                              child: ListTile(
                                leading: const Icon(Icons.event, color: Colors.blue),
                                title: Text(drive.companyName),
                                subtitle: Text('${drive.role} - ${drive.package} LPA'),
                                trailing: Text(
                                  '${drive.driveDate.day}/${drive.driveDate.month}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            );
                          },
                        );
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