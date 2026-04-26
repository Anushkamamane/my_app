import 'package:flutter/material.dart';
import '../../services/firebase_service.dart';
import 'application_form_screen.dart';

class JobDrivesScreen extends StatelessWidget {
  final String studentId;

  const JobDrivesScreen({super.key, required this.studentId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Drives")),
      body: StreamBuilder(
        stream: FirebaseService().getActiveDrives(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i];

              return Card(
                child: ListTile(
                  title: Text(d["company"]),
                  subtitle: Text(d["role"]),
                  trailing: ElevatedButton(
                    child: const Text("Apply"),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ApplicationFormScreen(
                            driveId: d.id,
                            company: d["company"],
                            role: d["role"],
                            studentId: studentId,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}