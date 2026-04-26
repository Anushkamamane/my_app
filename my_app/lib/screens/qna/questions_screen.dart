import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'question_detail_screen.dart';

class QuestionsScreen extends StatefulWidget {
  final bool isAdmin;
  const QuestionsScreen({super.key, required this.isAdmin});

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  final TextEditingController _questionController = TextEditingController();
  String? currentUserId;
  String? currentUserName;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      currentUserId = user.uid;
      
      // Get user name from Firestore users collection
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .get();
        
        if (doc.exists && doc.data()?['name'] != null) {
          currentUserName = doc.data()?['name'];
          print('✅ User name from registration: $currentUserName');
        } else {
          // Fallback to email if no name in Firestore
          currentUserName = user.email?.split('@').first ?? 'Student';
          print('⚠️ Using email name: $currentUserName');
        }
      } catch (e) {
        currentUserName = user.email?.split('@').first ?? 'Student';
      }
      
      setState(() {});
    }
  }

  Future<void> _postQuestion() async {
    if (_questionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a question')),
      );
      return;
    }
    
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    // Use the registered name from users collection
    final String displayName = currentUserName ?? user.email?.split('@').first ?? 'Student';
    
    print('📝 Posting question as: $displayName (ID: ${user.uid})');
    
    try {
      await FirebaseFirestore.instance.collection('questions').add({
        'title': _questionController.text,
        'content': _questionController.text,
        'askedBy': user.uid,
        'askedByName': displayName,  // This will use registration name
        'askedAt': FieldValue.serverTimestamp(),
        'likes': 0,
        'dislikes': 0,
        'answers': [],
        'likedBy': [],
        'dislikedBy': [],
      });
      
      _questionController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Question posted as $displayName!')),
      );
      
    } catch (e) {
      print('❌ Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteQuestion(String id, String askedBy) async {
    if (currentUserId != askedBy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can only delete your own questions!')),
      );
      return;
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('questions').doc(id).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Question deleted!')),
      );
    }
  }

  Future<void> _deleteAllOldQuestions() async {
    final snapshot = await FirebaseFirestore.instance.collection('questions').get();
    for (var doc in snapshot.docs) {
      await doc.reference.delete();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All old questions deleted! Now post a NEW one.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Q&A Forum'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _deleteAllOldQuestions,
            tooltip: 'Delete All Old Questions',
          ),
        ],
      ),
      body: Column(
        children: [
          // Show current user name
          if (currentUserName != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: Colors.green.shade50,
              child: Row(
                children: [
                  Icon(Icons.person, size: 16, color: Colors.green),
                  const SizedBox(width: 8),
                  Text(
                    'Posting as: $currentUserName',
                    style: TextStyle(fontSize: 12, color: Colors.green.shade700),
                  ),
                ],
              ),
            ),
          
          // Post form
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey.shade100,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    decoration: const InputDecoration(
                      hintText: 'Ask a question...',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _postQuestion,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('POST'),
                ),
              ],
            ),
          ),
          
          // Questions list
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
                        Icon(Icons.question_answer, size: 60, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No questions yet'),
                        SizedBox(height: 8),
                        Text('Click POST to ask a question', style: TextStyle(fontSize: 12)),
                      ],
                    ),
                  );
                }
                
                return ListView.builder(
                  itemCount: questions.length,
                  itemBuilder: (context, index) {
                    final doc = questions[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final askedBy = data['askedBy'] ?? '';
                    final askedByName = data['askedByName'] ?? 'Unknown';
                    final isOwner = currentUserId == askedBy;
                    
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.deepPurple.shade100,
                          child: Text(
                            askedByName.isNotEmpty ? askedByName[0].toUpperCase() : '?',
                          ),
                        ),
                        title: Text(
                          data['title'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Asked by $askedByName',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                        trailing: isOwner
                            ? IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteQuestion(doc.id, askedBy),
                              )
                            : null,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => QuestionDetailScreen(
                                questionId: doc.id,
                                questionData: data,
                                currentUserId: currentUserId,
                                currentUserName: askedByName,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}