import 'package:flutter/material.dart';
import '../../services/firebase_service.dart';

class AdminTnpPanel extends StatefulWidget {
  const AdminTnpPanel({super.key});

  @override
  State<AdminTnpPanel> createState() => _AdminTnpPanelState();
}

class _AdminTnpPanelState extends State<AdminTnpPanel> {
  final company = TextEditingController();
  final role = TextEditingController();

  void postDrive() async {
    await FirebaseService().postDrive({
      "company": company.text,
      "role": role.text,
      "status": "Active",
      "createdAt": DateTime.now(),
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Drive Posted")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Post Drive")),
      body: Column(
        children: [
          TextField(controller: company, decoration: const InputDecoration(labelText: "Company")),
          TextField(controller: role, decoration: const InputDecoration(labelText: "Role")),
          ElevatedButton(onPressed: postDrive, child: const Text("Post")),
        ],
      ),
    );
  }
}