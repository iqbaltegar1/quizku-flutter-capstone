import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../models/question.dart';
import '../models/quiz.dart';
import 'create_edit_question_screen.dart';

class QuestionListScreen extends StatefulWidget {
  final Quiz quiz;

  const QuestionListScreen({super.key, required this.quiz});

  @override
  State<QuestionListScreen> createState() => _QuestionListScreenState();
}

class _QuestionListScreenState extends State<QuestionListScreen> {
  late Future<List<Question>> _questionsFuture;

  @override
  void initState() {
    super.initState();
    _refreshQuestionList();
  }

  void _refreshQuestionList() {
    setState(() {
      _questionsFuture = DatabaseService.instance.readQuestionsForQuiz(widget.quiz.id!);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Questions for ${widget.quiz.title}'),
      ),
      body: FutureBuilder<List<Question>>(
        future: _questionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No questions found. Add one!'));
          } else {
            final questions = snapshot.data!;
            return ListView.builder(
              itemCount: questions.length,
              itemBuilder: (context, index) {
                final question = questions[index];
                return ListTile(
                  title: Text(question.questionText),
                  subtitle: Text('Correct: ${question.correctAnswer}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CreateEditQuestionScreen(
                                  quiz: widget.quiz,
                                  question: question,
                                ),
                              ),
                            );
                            _refreshQuestionList();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Confirm Delete'),
                                content: const Text('Are you sure you want to delete this question?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      await DatabaseService.instance.deleteQuestion(question.id!);
                                      Navigator.pop(context);
                                      _refreshQuestionList();
                                    },
                                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                );
              },
            );
          }
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CreateEditQuestionScreen(quiz: widget.quiz),
            ),
          );
          _refreshQuestionList();
        },
        child: const Icon(Icons.add),
        tooltip: 'Add Question',
      ),
    );
  }
}
