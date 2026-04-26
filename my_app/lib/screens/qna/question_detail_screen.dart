import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/notification_service.dart';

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
  List answers = [];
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
      'answeredAt': FieldValue.serverTimestamp(),
    };

    final updatedAnswers = [...answers, answer];

    await FirebaseFirestore.instance
        .collection('questions')
        .doc(widget.questionId)
        .update({
      'answers': updatedAnswers,
    });

    if (widget.questionData['askedBy'] != widget.currentUserId) {
      await NotificationService.sendNotificationToUser(
        widget.questionData['askedBy'],
        'New Answer',
        '${widget.currentUserName} answered your question',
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
    
    await FirebaseFirestore.instance
        .collection('questions')
        .doc(widget.questionId)
        .update({
      'likes': likes + 1,
      'likedBy': likedBy,
    });
    
    setState(() {
      likes++;
      hasLiked = true;
    });
  }

  Future<void> _deleteQuestion() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question'),
        content: const Text('Delete this question and all answers?'),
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
      try {
        await FirebaseFirestore.instance
            .collection('questions')
            .doc(widget.questionId)
            .delete();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Question deleted!')),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.currentUserId == widget.questionData['askedBy'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Question Details'),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
        actions: [
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteQuestion,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.questionData['title'],
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(widget.questionData['content']),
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
                                Icon(Icons.thumb_up, size: 16, color: hasLiked ? Colors.green : Colors.grey),
                                const SizedBox(width: 4),
                                Text('$likes'),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Asked by ${widget.questionData['askedByName']}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Answers header
            Row(
              children: [
                const Text('Answers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text('${answers.length}', style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
            const Divider(),
            
            // Answers list
            if (answers.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No answers yet')),
              )
            else
              ...answers.map((answer) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.deepPurple.shade100,
                            child: Text(
                              (answer['answeredByName'] ?? 'U')[0].toUpperCase(),
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              answer['answeredByName'] ?? 'User',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(answer['content']),
                    ],
                  ),
                ),
              )),
            
            const SizedBox(height: 20),
            
            // Answer input
            Card(
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _answerController,
                      decoration: const InputDecoration(
                        hintText: 'Write your answer...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.edit),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _postAnswer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Post Answer'),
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