import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firebase_service.dart';
import '../../models/application_model.dart';
import 'resume_screen.dart';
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
  bool _hasResume = false;
  String? _resumeName;
  bool _isLoading = true;

  @override
void initState() {
  super.initState();
  _currentUser = FirebaseAuth.instance.currentUser;
  _loadStudentDataAndAutoFill(); // Call this instead of _loadUserData
}

  @override
  void dispose() {
    _branchController.dispose();
    _cgpaController.dispose();
    _resumeLinkController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadStudentData() async {
    if (_currentUser == null) return;
    
    setState(() => _isLoading = true);
    
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .get();
      
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _studentName = data['name'] ?? _currentUser!.displayName ?? 'Student';
          _studentEmail = _currentUser!.email ?? '';
          _hasResume = data['hasResume'] ?? false;
          _resumeName = data['resumeName'];
          
          // Auto-fill phone if available
          if (data['phone'] != null && _phoneController.text.isEmpty) {
            _phoneController.text = data['phone'];
          }
          
          // Auto-fill branch if available
          if (data['branch'] != null && _branchController.text.isEmpty) {
            _branchController.text = data['branch'];
          }
          
          // Auto-fill CGPA if available
          if (data['cgpa'] != null && _cgpaController.text.isEmpty) {
            _cgpaController.text = data['cgpa'].toString();
          }
        });
      } else {
        setState(() {
          _studentName = _currentUser!.displayName ?? 'Student';
          _studentEmail = _currentUser!.email ?? '';
        });
      }
    } catch (e) {
      print('Error loading student data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<bool> _checkResumeBeforeApplying() async {
    if (_hasResume) return true;
    
    final shouldContinue = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.orange, size: 28),
            SizedBox(width: 8),
            Text('Resume Required'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text('You need to upload your resume before applying for drives.'),
            SizedBox(height: 12),
            Text(
              'Why?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 4),
            Text('• Recruiters review resumes for shortlisting'),
            Text('• Complete applications get priority'),
            Text('• Saves time during placement process'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context, true);
              // Navigate to resume screen
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ResumeScreen()),
              );
            },
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload Resume'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    ) ?? false;
    
    return shouldContinue;
  }
// Add this method to load and auto-fill from resume/student data
Future<void> _loadStudentDataAndAutoFill() async {
  if (_currentUser == null) return;
  
  setState(() => _isLoading = true);
  
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser!.uid)
        .get();
    
    if (doc.exists) {
      final data = doc.data()!;
      
      setState(() {
        _studentName = data['name'] ?? _currentUser!.displayName ?? 'Student';
        _studentEmail = _currentUser!.email ?? '';
        _hasResume = data['hasResume'] ?? false;
        _resumeName = data['resumeName'];
        
        // AUTO-FILL: Pre-fill branch from saved data
        if (data['branch'] != null && _branchController.text.isEmpty) {
          _branchController.text = data['branch'];
        }
        
        // AUTO-FILL: Pre-fill CGPA from saved data
        if (data['cgpa'] != null && _cgpaController.text.isEmpty) {
          _cgpaController.text = data['cgpa'].toString();
        }
        
        // AUTO-FILL: Pre-fill phone from saved data
        if (data['phone'] != null && _phoneController.text.isEmpty) {
          _phoneController.text = data['phone'];
        }
        
        // AUTO-FILL: Pre-fill resume link if available
        if (data['resumeUrl'] != null && _resumeLinkController.text.isEmpty) {
          _resumeLinkController.text = data['resumeUrl'];
        }
        
        // AUTO-FILL: Also check extractedData
        if (data['extractedData'] != null) {
          final extracted = data['extractedData'] as Map<String, dynamic>;
          if (extracted['branch'] != null && _branchController.text.isEmpty) {
            _branchController.text = extracted['branch'];
          }
          if (extracted['cgpa'] != null && _cgpaController.text.isEmpty) {
            _cgpaController.text = extracted['cgpa'];
          }
          if (extracted['phone'] != null && _phoneController.text.isEmpty) {
            _phoneController.text = extracted['phone'];
          }
        }
      });
    }
  } catch (e) {
    print('Error loading data: $e');
  } finally {
    setState(() => _isLoading = false);
  }
}
  Future<void> _submitApplication() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    // Check if resume exists
    final hasResume = await _checkResumeBeforeApplying();
    if (!hasResume) return;
    
    setState(() => _isSubmitting = true);

    try {
      // Get fresh resume URL if needed
      String? resumeUrl;
      if (_hasResume) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser!.uid)
            .get();
        resumeUrl = userDoc.data()?['resumeUrl'];
      }
      
      final application = ApplicationModel(
        studentId: _currentUser!.uid,
        studentName: _studentName!,
        driveId: widget.driveId,
        companyName: widget.companyName,
        role: widget.role,
        branch: _branchController.text.trim(),
        cgpa: double.parse(_cgpaController.text.trim()),
        resumeLink: resumeUrl ?? _resumeLinkController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _studentEmail!,
        appliedAt: DateTime.now(),
      );

      await FirebaseService.addApplication(application);
      
      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('✅ Application Submitted Successfully!'),
                Text(
                  'You applied for ${widget.companyName} - ${widget.role}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error submitting application: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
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
        actions: [
          if (_hasResume)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 20),
                  SizedBox(width: 4),
                  Text('Resume Ready', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Resume Status Warning
                    if (!_hasResume)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning, color: Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Please upload your resume before applying',
                                style: TextStyle(color: Colors.orange.shade800),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const ResumeScreen()),
                                );
                              },
                              child: const Text('Upload Now'),
                            ),
                          ],
                        ),
                      ),
                    
                    // Drive Details Card
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Drive Details',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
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
                    
                    // Your Information Card
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Your Information',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const Divider(),
                            TextFormField(
                              controller: _branchController,
                              decoration: const InputDecoration(
                                labelText: 'Branch',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.school),
                              ),
                              validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _cgpaController,
                              decoration: const InputDecoration(
                                labelText: 'CGPA',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.grade),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value?.isEmpty ?? true) return 'Required';
                                final cgpa = double.tryParse(value!);
                                if (cgpa == null || cgpa < 0 || cgpa > 10) {
                                  return 'Enter valid CGPA (0-10)';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _phoneController,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.phone),
                              ),
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                if (value?.isEmpty ?? true) return 'Required';
                                if (value!.length != 10) return 'Enter 10-digit number';
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            if (!_hasResume)
                              TextFormField(
                                controller: _resumeLinkController,
                                decoration: const InputDecoration(
                                  labelText: 'Resume Link (Google Drive/Cloud)',
                                  border: OutlineInputBorder(),
                                  prefixIcon: Icon(Icons.link),
                                ),
                                validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
                              )
                            else
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.green.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle, color: Colors.green),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Resume Uploaded',
                                            style: TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            _resumeName ?? 'Your resume is ready',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => const ResumeScreen()),
                                        );
                                      },
                                      child: const Text('Update'),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Submit Button
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitApplication,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: _hasResume ? Colors.green : Colors.grey,
                        foregroundColor: Colors.white,
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(_hasResume ? Icons.send : Icons.warning),
                                const SizedBox(width: 8),
                                Text(
                                  _hasResume ? 'Submit Application' : 'Upload Resume First',
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Note
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info, color: Colors.blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Your application will be reviewed by the TPO. Shortlisted candidates will be notified.',
                              style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                            ),
                          ),
                        ],
                      ),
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

// Make sure you have this import at the top
// import 'resume_screen.dart';