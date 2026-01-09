import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/quiz.dart';
import 'create_edit_quiz_screen.dart';
import 'question_list_screen.dart';

class QuizManagementScreen extends StatefulWidget {
  const QuizManagementScreen({super.key});

  @override
  State<QuizManagementScreen> createState() => _QuizManagementScreenState();
}

class _QuizManagementScreenState extends State<QuizManagementScreen> {
  late Future<List<Quiz>> _quizzesFuture;

  @override
  void initState() {
    super.initState();
    _refreshQuizList();
  }

  void _refreshQuizList() {
    setState(() {
      _quizzesFuture = DatabaseService.instance.readAllQuizzes();
    });
  }

  // Navigate to the create/edit screen and refresh the list upon return
  void _navigateToCreateEditScreen({Quiz? quiz}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CreateEditQuizScreen(quiz: quiz)),
    );
    _refreshQuizList(); // Refresh the list after the screen is popped
  }

  // Show a confirmation dialog before deleting a quiz
  void _deleteQuiz(int id) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Delete'),
          content: const Text('Are you sure you want to delete this quiz and all its questions?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
              onPressed: () async {
                await DatabaseService.instance.deleteQuiz(id);
                Navigator.of(context).pop();
                _refreshQuizList();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Management'),
      ),
      body: FutureBuilder<List<Quiz>>(
        future: _quizzesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No quizzes found. Create one!'));
          } else {
            final quizzes = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: quizzes.length,
              itemBuilder: (context, index) {
                final quiz = quizzes[index];
                return Card(
                  child: ListTile(
                    title: Text(quiz.title),
                    subtitle: Text('Category: ${quiz.category} | Difficulty: ${quiz.difficulty} | Time: ${quiz.timeLimit} min'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => QuestionListScreen(quiz: quiz),
                        ),
                      );
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.quiz, color: Colors.green),
                          tooltip: 'Manage Questions',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => QuestionListScreen(quiz: quiz),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _navigateToCreateEditScreen(quiz: quiz),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteQuiz(quiz.id!),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToCreateEditScreen(),
        child: const Icon(Icons.add),
        tooltip: 'Create Quiz',
      ),
    );
  }
}
