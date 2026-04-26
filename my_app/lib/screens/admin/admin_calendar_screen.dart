import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_service.dart';
import '../../models/drive_model.dart';

class AdminCalendarScreen extends StatelessWidget {
  const AdminCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DriveModel>>(
      stream: FirebaseService.getAllDrives(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final drives = snapshot.data!;
        
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Upcoming Drives', icon: Icon(Icons.event_upcoming)),
                  Tab(text: 'All Drives', icon: Icon(Icons.list)),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    // Upcoming Drives
                    ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: drives.where((d) => d.driveDate.isAfter(DateTime.now())).length,
                      itemBuilder: (context, index) {
                        final upcomingDrives = drives.where((d) => d.driveDate.isAfter(DateTime.now())).toList();
                        final drive = upcomingDrives[index];
                        return _buildDriveCard(drive);
                      },
                    ),
                    // All Drives
                    ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: drives.length,
                      itemBuilder: (context, index) {
                        return _buildDriveCard(drives[index]);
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

  Widget _buildDriveCard(DriveModel drive) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: ListTile(
        leading: Icon(Icons.business, color: _getStatusColor(drive.status)),
        title: Text(drive.companyName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Role: ${drive.role} | Package: ${drive.package} LPA'),
            Text('Drive Date: ${drive.driveDate.day}/${drive.driveDate.month}/${drive.driveDate.year}'),
            Text('Status: ${drive.status.toUpperCase()}'),
          ],
        ),
        isThreeLine: true,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _getStatusColor(drive.status).withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            drive.status,
            style: TextStyle(color: _getStatusColor(drive.status)),
          ),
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