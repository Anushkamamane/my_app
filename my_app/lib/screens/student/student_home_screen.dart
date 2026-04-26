import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/notification_service.dart';
import '../notifications_screen.dart';
import '../auth/login_screen.dart';
import 'resume_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  int _selectedIndex = 0;
  String? currentUserId;

  final List<Widget> _screens = [
    const AvailableDrivesScreen(),
    const StudentApplicationsScreen(),
    const StudentCalendarScreen(),
    const StudentQnaScreen(),
    const ResumeScreen(),
  ];

  final List<String> _titles = [
    'Available Drives',
    'My Applications',
    'Calendar',
    'Q&A Forum',
    'Resume',
  ];

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
        actions: [
          StreamBuilder<int>(
            stream: NotificationService.getUnreadNotificationCount(currentUserId ?? ''),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                      );
                    },
                    tooltip: 'Notifications',
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          // Add this to your appBar actions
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
          BottomNavigationBarItem(icon: Icon(Icons.work), label: 'Drives'),
          BottomNavigationBarItem(icon: Icon(Icons.assignment), label: 'My Apps'),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Calendar'),
          BottomNavigationBarItem(icon: Icon(Icons.question_answer), label: 'Q&A'),
          BottomNavigationBarItem(icon: Icon(Icons.description), label: 'Resume'),
        ],
      ),
    );
  }
}

// Available Drives Screen
class AvailableDrivesScreen extends StatefulWidget {
  const AvailableDrivesScreen({super.key});

  @override
  State<AvailableDrivesScreen> createState() => _AvailableDrivesScreenState();
}

class _AvailableDrivesScreenState extends State<AvailableDrivesScreen> {
  Set<String> appliedDriveIds = {};
  String? currentUserId;
  List<QueryDocumentSnapshot> allDrives = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    await _loadDrives();
    await _loadAppliedDrives();
    setState(() => isLoading = false);
  }

  Future<void> _loadDrives() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('drives').get();
      allDrives = snapshot.docs;
    } catch (e) {
      print('Error loading drives: $e');
    }
  }

  Future<void> _loadAppliedDrives() async {
    if (currentUserId == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('applications')
          .where('studentId', isEqualTo: currentUserId)
          .get();
      setState(() {
        appliedDriveIds = snapshot.docs.map((doc) => doc['driveId'] as String).toSet();
      });
    } catch (e) {
      print('Error loading applied drives: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final activeDrives = allDrives.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['status'] == 'active';
    }).toList();

    if (activeDrives.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.work_off, size: 80, color: Colors.grey),
            SizedBox(height: 20),
            Text('No active drives available', style: TextStyle(fontSize: 18)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: activeDrives.length,
        itemBuilder: (context, index) {
          final doc = activeDrives[index];
          final data = doc.data() as Map<String, dynamic>;
          final driveId = doc.id;
          final hasApplied = appliedDriveIds.contains(driveId);
          
          return Card(
            margin: const EdgeInsets.all(8),
            elevation: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.deepPurple.shade600, Colors.deepPurple.shade800],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['companyName'] ?? '',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['role'] ?? '',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow(Icons.attach_money, 'Package', '${data['package'] ?? ''} LPA'),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.location_on, 'Location', data['location'] ?? ''),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.event, 'Drive Date', _formatDate(data['driveDate'])),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.date_range, 'Last Date', _formatDate(data['lastDateToApply'])),
                      const SizedBox(height: 16),
                      Text(data['eligibilityCriteria'] ?? ''),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: hasApplied
                              ? null
                              : () async {
                                  final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ApplicationFormScreen(
                                        driveId: driveId,
                                        companyName: data['companyName'] ?? '',
                                        role: data['role'] ?? '',
                                      ),
                                    ),
                                  );
                                  if (result == true) {
                                    _loadAppliedDrives();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Application submitted!')),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: hasApplied ? Colors.green : Colors.deepPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          child: Text(hasApplied ? 'Applied ✓' : 'Apply Now'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 4),
        Expanded(child: Text(value)),
      ],
    );
  }

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Not specified';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString.toString().split('T')[0];
    }
  }
}

// Application Form Screen
class ApplicationFormScreen extends StatefulWidget {
  final String driveId;
  final String companyName;
  final String role;

  const ApplicationFormScreen({
    super.key,
    required this.driveId,
    required this.companyName,
    required this.role,
  });

  @override
  State<ApplicationFormScreen> createState() => _ApplicationFormScreenState();
}

class _ApplicationFormScreenState extends State<ApplicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _branchController = TextEditingController();
  final _cgpaController = TextEditingController();
  final _resumeLinkController = TextEditingController();
  final _phoneController = TextEditingController();
  
  bool _isSubmitting = false;
  User? _currentUser;
  String? _studentName;
  String? _studentEmail;

  @override
  void initState() {
    super.initState();
    _currentUser = FirebaseAuth.instance.currentUser;
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    if (_currentUser != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .get();
      if (doc.exists) {
        setState(() {
          _studentName = doc.data()?['name'] ?? _currentUser!.displayName ?? 'Student';
          _studentEmail = _currentUser!.email ?? '';
        });
      } else {
        setState(() {
          _studentName = _currentUser!.displayName ?? 'Student';
          _studentEmail = _currentUser!.email ?? '';
        });
      }
    }
  }

  Future<void> _submitApplication() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);

      try {
        final applicationData = {
          'studentId': _currentUser!.uid,
          'studentName': _studentName,
          'driveId': widget.driveId,
          'companyName': widget.companyName,
          'role': widget.role,
          'branch': _branchController.text.trim(),
          'cgpa': double.parse(_cgpaController.text.trim()),
          'resumeLink': _resumeLinkController.text.trim(),
          'phone': _phoneController.text.trim(),
          'email': _studentEmail,
          'status': 'pending',
          'appliedAt': Timestamp.now(),
        };

        await FirebaseFirestore.instance.collection('applications').add(applicationData);
        
        if (mounted) {
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      } finally {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Application Form'),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Drive Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const Divider(),
                      _buildInfoRow('Company', widget.companyName),
                      _buildInfoRow('Role', widget.role),
                      _buildInfoRow('Student Name', _studentName ?? 'Loading...'),
                      _buildInfoRow('Student Email', _studentEmail ?? 'Loading...'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Your Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const Divider(),
                      TextFormField(
                        controller: _branchController,
                        decoration: const InputDecoration(labelText: 'Branch', border: OutlineInputBorder(), prefixIcon: Icon(Icons.school)),
                        validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _cgpaController,
                        decoration: const InputDecoration(labelText: 'CGPA', border: OutlineInputBorder(), prefixIcon: Icon(Icons.grade)),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value?.isEmpty ?? true) return 'Required';
                          final cgpa = double.tryParse(value!);
                          if (cgpa == null || cgpa < 0 || cgpa > 10) return 'Enter valid CGPA (0-10)';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder(), prefixIcon: Icon(Icons.phone)),
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value?.isEmpty ?? true) return 'Required';
                          if (value!.length != 10) return 'Enter 10-digit number';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _resumeLinkController,
                        decoration: const InputDecoration(labelText: 'Resume Link', border: OutlineInputBorder(), prefixIcon: Icon(Icons.link)),
                        validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitApplication,
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), backgroundColor: Colors.green),
                child: _isSubmitting ? const CircularProgressIndicator(color: Colors.white) : const Text('Submit Application', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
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
}

// Student Applications Screen
class StudentApplicationsScreen extends StatelessWidget {
  const StudentApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Please login'));
    
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('applications')
          .where('studentId', isEqualTo: user.uid)
          .orderBy('appliedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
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
                SizedBox(height: 8),
                Text('Apply for drives to see them here', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: applications.length,
          itemBuilder: (context, index) {
            final data = applications[index].data() as Map<String, dynamic>;
            final status = data['status'] ?? 'pending';
            
            return Card(
              margin: const EdgeInsets.all(8),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                data['companyName'] ?? '',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              Text(data['role'] ?? '', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _getStatusColor(status).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 8),
                    _buildInfoRow('Applied on', _formatDate(data['appliedAt'])),
                    _buildInfoRow('Branch', data['branch'] ?? ''),
                    _buildInfoRow('CGPA', data['cgpa']?.toString() ?? ''),
                    _buildInfoRow('Phone', data['phone'] ?? ''),
                  ],
                ),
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
          SizedBox(width: 90, child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }
    return timestamp.toString().split(' ')[0];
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

// Student Calendar Screen - WORKING VERSION
class StudentCalendarScreen extends StatelessWidget {
  const StudentCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                _buildMyApplicationsTab(),
                _buildUpcomingDrivesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyApplicationsTab() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text('Please login'));
    
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('applications')
          .where('studentId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final apps = snapshot.data!.docs;
        if (apps.isEmpty) return const Center(child: Text('No applications'));
        
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: apps.length,
          itemBuilder: (context, index) {
            final data = apps[index].data() as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                leading: const Icon(Icons.check_circle, color: Colors.green),
                title: Text(data['companyName'] ?? ''),
                subtitle: Text(data['role'] ?? ''),
                trailing: Text(_formatDate(data['appliedAt'])),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUpcomingDrivesTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('drives').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final drives = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['status'] == 'active';
        }).toList();
        
        if (drives.isEmpty) return const Center(child: Text('No upcoming drives'));
        
        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: drives.length,
          itemBuilder: (context, index) {
            final data = drives[index].data() as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                leading: const Icon(Icons.event, color: Colors.deepPurple),
                title: Text(data['companyName'] ?? ''),
                subtitle: Text('${data['role'] ?? ''} - ${data['package'] ?? ''} LPA'),
                trailing: Text(_formatDriveDate(data['driveDate'])),
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      return '${date.day}/${date.month}/${date.year}';
    }
    return timestamp.toString().split(' ')[0];
  }

  String _formatDriveDate(dynamic dateString) {
    if (dateString == null) return 'TBD';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}';
    } catch (e) {
      return dateString.toString().split('T')[0];
    }
  }
}

// Student Q&A Screen - WORKING VERSION
class StudentQnaScreen extends StatefulWidget {
  const StudentQnaScreen({super.key});

  @override
  State<StudentQnaScreen> createState() => _StudentQnaScreenState();
}

class _StudentQnaScreenState extends State<StudentQnaScreen> {
  final TextEditingController _questionController = TextEditingController();
  String? currentUserId;
  String? currentUserName;

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    if (currentUserId != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();
      if (doc.exists) {
        currentUserName = doc.data()?['name'] ?? 'Student';
      } else {
        currentUserName = 'Student';
      }
    }
  }

  Future<void> _postQuestion() async {
    if (_questionController.text.trim().isEmpty) return;
    if (currentUserId == null) return;

    try {
      await FirebaseFirestore.instance.collection('questions').add({
        'title': _questionController.text.trim(),
        'content': _questionController.text.trim(),
        'askedBy': currentUserId,
        'askedByName': currentUserName,
        'askedAt': Timestamp.now(),
        'likes': 0,
        'likedBy': [],
        'dislikes': 0,
        'dislikedBy': [],
        'answers': [],
      });
      _questionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Question posted!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _questionController,
                  decoration: const InputDecoration(
                    hintText: 'Ask a question about placements, drives, etc...',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.question_answer),
                  ),
                  maxLines: 2,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _postQuestion,
                icon: const Icon(Icons.send),
                label: const Text('Post'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('questions')
                .orderBy('askedAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              
              final questions = snapshot.data!.docs;
              
              if (questions.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.question_answer, size: 80, color: Colors.grey),
                      SizedBox(height: 20),
                      Text('No questions yet', style: TextStyle(fontSize: 18)),
                      SizedBox(height: 8),
                      Text('Be the first to ask a question!', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }
              
              return ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: questions.length,
                itemBuilder: (context, index) {
                  final doc = questions[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final answersCount = (data['answers'] as List?)?.length ?? 0;
                  final likes = data['likes'] ?? 0;
                  
                  return Card(
                    margin: const EdgeInsets.all(8),
                    elevation: 2,
                    child: InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => QuestionDetailScreen(
                              questionId: doc.id,
                              questionData: data,
                              currentUserId: currentUserId,
                              currentUserName: currentUserName,
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Colors.deepPurple.shade100,
                                  radius: 20,
                                  child: Text(
                                    (data['askedByName'] ?? 'U')[0].toUpperCase(),
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        data['title'],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        'Asked by ${data['askedByName']} • ${_formatDate(data['askedAt'])}',
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              data['content'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.thumb_up, size: 16, color: Colors.green),
                                      const SizedBox(width: 4),
                                      Text('$likes', style: const TextStyle(color: Colors.green)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.message, size: 16, color: Colors.blue),
                                      const SizedBox(width: 4),
                                      Text('$answersCount answers', style: const TextStyle(color: Colors.blue)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inDays > 7) {
        return '${date.day}/${date.month}/${date.year}';
      } else if (difference.inDays > 0) {
        return '${difference.inDays} days ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hours ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minutes ago';
      } else {
        return 'Just now';
      }
    }
    return 'Unknown';
  }
}

// Question Detail Screen
class QuestionDetailScreen extends StatefulWidget {
  final String questionId;
  final Map<String, dynamic> questionData;
  final String? currentUserId;
  final String? currentUserName;

  const QuestionDetailScreen({
    super.key,
    required this.questionId,
    required this.questionData,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<QuestionDetailScreen> createState() => _QuestionDetailScreenState();
}

class _QuestionDetailScreenState extends State<QuestionDetailScreen> {
  final TextEditingController _answerController = TextEditingController();
  List<dynamic> answers = [];
  int likes = 0;
  bool hasLiked = false;

  @override
  void initState() {
    super.initState();
    answers = List.from(widget.questionData['answers'] ?? []);
    likes = widget.questionData['likes'] ?? 0;
    hasLiked = (widget.questionData['likedBy'] as List?)?.contains(widget.currentUserId) ?? false;
  }

  Future<void> _postAnswer() async {
    if (_answerController.text.trim().isEmpty) return;
    if (widget.currentUserId == null) return;

    final answer = {
      'content': _answerController.text.trim(),
      'answeredBy': widget.currentUserId,
      'answeredByName': widget.currentUserName ?? 'User',
      'answeredAt': Timestamp.now(),
    };

    final updatedAnswers = List<Map<String, dynamic>>.from(answers);
    updatedAnswers.add(answer);

    await FirebaseFirestore.instance.collection('questions').doc(widget.questionId).update({
      'answers': updatedAnswers,
    });

    // Send notification to question owner
    if (widget.questionData['askedBy'] != widget.currentUserId) {
      await NotificationService.sendNotificationToUser(
        widget.questionData['askedBy'],
        '📢 New Answer on Your Question!',
        '${widget.currentUserName} answered: ${_answerController.text.trim().substring(0, _answerController.text.trim().length > 50 ? 50 : _answerController.text.trim().length)}...',
        'answer',
      );
    }

    setState(() {
      answers = updatedAnswers;
      _answerController.clear();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Answer posted!')),
    );
  }

  Future<void> _toggleLike() async {
    if (hasLiked) return;
    
    final likedBy = List<String>.from(widget.questionData['likedBy'] ?? []);
    likedBy.add(widget.currentUserId!);
    
    await FirebaseFirestore.instance.collection('questions').doc(widget.questionId).update({
      'likes': likes + 1,
      'likedBy': likedBy,
    });
    
    setState(() {
      likes++;
      hasLiked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Question Details'),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.questionData['title'],
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(widget.questionData['content'], style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        InkWell(
                          onTap: _toggleLike,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: hasLiked ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.thumb_up, size: 18, color: hasLiked ? Colors.green : Colors.grey),
                                const SizedBox(width: 4),
                                Text('$likes', style: TextStyle(color: hasLiked ? Colors.green : Colors.grey)),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Asked by ${widget.questionData['askedByName']}',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Text('Answers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(12)),
                  child: Text('${answers.length}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ],
            ),
            const Divider(),
            if (answers.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 50, color: Colors.grey),
                      SizedBox(height: 10),
                      Text('No answers yet', style: TextStyle(fontSize: 16, color: Colors.grey)),
                      Text('Be the first to answer!', style: TextStyle(fontSize: 14, color: Colors.grey)),
                    ],
                  ),
                ),
              )
            else
              ...List.generate(answers.length, (index) {
                final answer = answers[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.deepPurple.shade100,
                              child: Text((answer['answeredByName'] ?? 'U')[0].toUpperCase(), style: const TextStyle(fontSize: 12)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(answer['answeredByName'] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text(_formatDate(answer['answeredAt']), style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(answer['content'], style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 20),
            Card(
              elevation: 2,
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _answerController,
                      decoration: const InputDecoration(
                        hintText: 'Write your answer here...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.edit),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _postAnswer,
                        icon: const Icon(Icons.send),
                        label: const Text('Post Answer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    if (timestamp is Timestamp) {
      final date = timestamp.toDate();
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inDays > 7) {
        return '${date.day}/${date.month}/${date.year}';
      } else if (difference.inDays > 0) {
        return '${difference.inDays} days ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hours ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minutes ago';
      } else {
        return 'Just now';
      }
    }
    return 'Unknown';
  }
}