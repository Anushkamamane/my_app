import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:convert';

class ResumeScreen extends StatefulWidget {
  const ResumeScreen({super.key});

  @override
  State<ResumeScreen> createState() => _ResumeScreenState();
}

class _ResumeScreenState extends State<ResumeScreen> {
  String? currentUserId;
  String? fileName;
  String? resumeUrl;
  bool isLoading = true;
  bool isUploading = false;
  bool isExtracting = false;
  Map<String, String> extractedData = {};

  @override
  void initState() {
    super.initState();
    currentUserId = FirebaseAuth.instance.currentUser?.uid;
    _loadResume();
  }

  Future<void> _loadResume() async {
    if (currentUserId == null) return;
    
    setState(() => isLoading = true);
    
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();
      
      if (userDoc.exists) {
        final data = userDoc.data()!;
        setState(() {
          fileName = data['resumeName'] as String?;
          resumeUrl = data['resumeUrl'] as String?;
          final extracted = data['extractedData'];
          if (extracted != null && extracted is Map) {
            extractedData = Map<String, String>.from(extracted);
          }
        });
      }
    } catch (e) {
      print('Error loading resume: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }

  // Extract data from text (simulate parsing resume content)
  Map<String, String> _extractDataFromText(String text) {
    Map<String, String> extracted = {};
    
    // Extract Name (assuming first line or after "Name:")
    RegExp nameRegex = RegExp(r'Name:?\s*([^\n]+)', caseSensitive: false);
    RegExp emailRegex = RegExp(r'[\w\.-]+@[\w\.-]+\.\w+');
    RegExp phoneRegex = RegExp(r'(\+?[\d\s\-]{10,15})');
    RegExp branchRegex = RegExp(r'(Computer|IT|Mechanical|Civil|Electrical|Electronics|ENTC)\s*(Science|Engineering)?', caseSensitive: false);
    RegExp cgpaRegex = RegExp(r'CGPA:?\s*(\d+\.?\d*)', caseSensitive: false);
    
    // Try to find name
    final nameMatch = nameRegex.firstMatch(text);
    if (nameMatch != null) {
      extracted['name'] = nameMatch.group(1)?.trim() ?? '';
    } else {
      // Use first line as name
      final lines = text.split('\n');
      if (lines.isNotEmpty && lines[0].trim().isNotEmpty) {
        extracted['name'] = lines[0].trim();
      }
    }
    
    // Extract Email
    final emailMatch = emailRegex.firstMatch(text);
    if (emailMatch != null) {
      extracted['email'] = emailMatch.group(0) ?? '';
    }
    
    // Extract Phone
    final phoneMatch = phoneRegex.firstMatch(text);
    if (phoneMatch != null) {
      String phone = phoneMatch.group(0) ?? '';
      phone = phone.replaceAll(RegExp(r'[\s\-+]'), '');
      if (phone.length >= 10) {
        extracted['phone'] = phone.substring(phone.length - 10);
      }
    }
    
    // Extract Branch
    final branchMatch = branchRegex.firstMatch(text);
    if (branchMatch != null) {
      extracted['branch'] = branchMatch.group(0)?.trim() ?? '';
    }
    
    // Extract CGPA
    final cgpaMatch = cgpaRegex.firstMatch(text);
    if (cgpaMatch != null) {
      extracted['cgpa'] = cgpaMatch.group(1)?.trim() ?? '';
    }
    
    return extracted;
  }

  Future<void> _uploadResume() async {
    try {
      final html.FileUploadInputElement uploadInput = html.FileUploadInputElement();
      uploadInput.accept = '.pdf,.doc,.docx,.txt';
      uploadInput.click();
      
      uploadInput.onChange.listen((event) async {
        final files = uploadInput.files;
        if (files == null || files.isEmpty) return;
        
        final file = files[0];
        final resumeName = file.name;
        
        setState(() {
          isUploading = true;
          isExtracting = true;
        });
        
        final reader = html.FileReader();
        
        // Try to read as text for extraction
        if (file.type == 'text/plain' || resumeName.endsWith('.txt')) {
          reader.readAsText(file);
        } else {
          // For PDF/DOC, we'll simulate extraction with a dialog
          reader.readAsText(file); // This will fail for binary files
        }
        
        reader.onLoadEnd.listen((event) async {
          String extractedText = '';
          Map<String, String> extractedInfo = {};
          
          try {
            extractedText = reader.result as String;
            extractedInfo = _extractDataFromText(extractedText);
          } catch (e) {
            // For binary files, show manual entry dialog
            extractedInfo = await _showManualDataEntryDialog() ?? {};
          }
          
          setState(() {
            extractedData = extractedInfo;
            isExtracting = false;
          });
          
          // Store in Firestore - Fix type errors
          final updateData = <String, dynamic>{
            'resumeName': resumeName,
            'resumeUploadedAt': Timestamp.now(),
            'hasResume': true,
            'resumeUrl': 'resume_${DateTime.now().millisecondsSinceEpoch}',
            'extractedData': extractedInfo,
          };
          
          // Also update user profile with extracted data
          
          if (extractedInfo['phone'] != null && extractedInfo['phone']!.isNotEmpty) {
            updateData['phone'] = extractedInfo['phone']!;
          }
          if (extractedInfo['branch'] != null && extractedInfo['branch']!.isNotEmpty) {
            updateData['branch'] = extractedInfo['branch']!;
          }
          if (extractedInfo['cgpa'] != null && extractedInfo['cgpa']!.isNotEmpty) {
            updateData['cgpa'] = double.tryParse(extractedInfo['cgpa']!) ?? 0;
          }
          
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUserId)
              .set(updateData, SetOptions(merge: true));
          
          setState(() {
            fileName = resumeName;
            resumeUrl = updateData['resumeUrl'] as String?;
            isUploading = false;
          });
          
          if (mounted) {
            String message = 'Resume uploaded! ';
            if (extractedInfo.isNotEmpty) {
              message += 'We found: ${extractedInfo.keys.join(', ')}';
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message), backgroundColor: Colors.green),
            );
          }
        });
      });
    } catch (e) {
      setState(() {
        isUploading = false;
        isExtracting = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<Map<String, String>?> _showManualDataEntryDialog() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final branchController = TextEditingController();
    final cgpaController = TextEditingController();
    
    return showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Enter Your Details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: branchController,
                decoration: const InputDecoration(
                  labelText: 'Branch',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.school),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: cgpaController,
                decoration: const InputDecoration(
                  labelText: 'CGPA',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.grade),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () {
              final data = <String, String>{};
              if (nameController.text.isNotEmpty) data['name'] = nameController.text;
              if (phoneController.text.isNotEmpty) data['phone'] = phoneController.text;
              if (branchController.text.isNotEmpty) data['branch'] = branchController.text;
              if (cgpaController.text.isNotEmpty) data['cgpa'] = cgpaController.text;
              Navigator.pop(context, data);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _viewResume() async {
    if (fileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No resume found'), backgroundColor: Colors.orange),
      );
      return;
    }
    
    // Show resume info
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Resume: $fileName'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Extracted Information:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (extractedData.isNotEmpty)
              ...extractedData.entries.map((entry) => 
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('${entry.key}: ${entry.value}'),
                )
              ),
            if (extractedData.isEmpty)
              const Text('No data extracted from resume'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteResume() async {
    if (fileName == null) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Resume'),
        content: const Text('Are you sure you want to delete your resume?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(currentUserId)
                  .update({
                'resumeName': FieldValue.delete(),
                'hasResume': FieldValue.delete(),
                'resumeUploadedAt': FieldValue.delete(),
                'resumeUrl': FieldValue.delete(),
                'extractedData': FieldValue.delete(),
              });
              
              setState(() {
                fileName = null;
                resumeUrl = null;
                extractedData = {};
              });
              
              Navigator.pop(context);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Resume deleted'), backgroundColor: Colors.orange),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Resume'),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
        actions: [
          if (fileName != null)
            IconButton(
              icon: const Icon(Icons.info),
              onPressed: _viewResume,
              tooltip: 'Resume Info',
            ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Resume Status Card
                  Card(
                    elevation: 4,
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: fileName != null
                              ? [Colors.green.shade100, Colors.green.shade50]
                              : [Colors.orange.shade100, Colors.orange.shade50],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          isExtracting
                              ? const CircularProgressIndicator()
                              : Icon(
                                  fileName != null ? Icons.check_circle : Icons.cloud_upload,
                                  size: 60,
                                  color: fileName != null ? Colors.green : Colors.orange,
                                ),
                          const SizedBox(height: 16),
                          Text(
                            fileName != null ? 'Resume Uploaded' : 'No Resume Found',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: fileName != null ? Colors.green.shade800 : Colors.orange.shade800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (fileName != null) ...[
                            Text(fileName!, style: const TextStyle(fontSize: 14)),
                            const SizedBox(height: 8),
                            if (extractedData.isNotEmpty)
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: extractedData.entries.map((entry) => 
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${entry.key}: ${entry.value.length > 15 ? entry.value.substring(0, 15) + '...' : entry.value}',
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  ),
                                ).toList(),
                              ),
                          ],
                          const SizedBox(height: 16),
                          if (fileName != null)
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _viewResume,
                                    icon: const Icon(Icons.info),
                                    label: const Text('Info'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _deleteResume,
                                    icon: const Icon(Icons.delete),
                                    label: const Text('Delete'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Upload Section
                  if (fileName == null)
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(Icons.upload_file, size: 50, color: Colors.deepPurple),
                            const SizedBox(height: 16),
                            const Text(
                              'Upload Your Resume',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'We\'ll extract your details automatically',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: isUploading ? null : _uploadResume,
                                icon: isUploading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.cloud_upload),
                                label: Text(isUploading ? 'Uploading...' : 'Choose File'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 24),
                  
                  // Auto-fill Info Card
                  if (extractedData.isNotEmpty)
                    Card(
                      elevation: 2,
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.auto_awesome, color: Colors.green.shade700),
                                const SizedBox(width: 8),
                                Text(
                                  'Auto-Fill Enabled!',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your application forms will be automatically filled with your resume data.',
                              style: TextStyle(color: Colors.green.shade700),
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
}