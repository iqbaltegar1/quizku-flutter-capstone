import 'dart:io';
import 'package:flutter/material.dart';
import '../models/quiz_session.dart';
import '../models/question.dart';

class QuizResultScreen extends StatelessWidget {
  final QuizSession session;
  final List<Question> questions;
  final Map<int, String> userAnswers;

  const QuizResultScreen({
    super.key,
    required this.session,
    required this.questions,
    required this.userAnswers,
  });

  @override
  Widget build(BuildContext context) {
    final correctCount = questions.where((q) {
      final userAnswer = userAnswers[q.id] ?? '';
      return userAnswer.toUpperCase() == q.correctAnswer.toUpperCase();
    }).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Results'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Score Card
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    Text(
                      'Your Score',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${session.score.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$correctCount out of ${questions.length} correct',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: session.score / 100,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade300,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Statistics
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Time Taken',
                    _formatDuration(session.duration),
                    Icons.timer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Accuracy',
                    '${session.score.toStringAsFixed(1)}%',
                    Icons.track_changes,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Review Answers
            Text(
              'Review Your Answers',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            ...questions.asMap().entries.map((entry) {
              final index = entry.key;
              final question = entry.value;
              final userAnswer = userAnswers[question.id] ?? '';
              final isCorrect = userAnswer.toUpperCase() == question.correctAnswer.toUpperCase();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: isCorrect ? Colors.green : Colors.red,
                    child: Icon(
                      isCorrect ? Icons.check : Icons.close,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    'Question ${index + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isCorrect ? Colors.green : Colors.red,
                    ),
                  ),
                  subtitle: Text(
                    isCorrect ? 'Correct' : 'Incorrect',
                    style: TextStyle(
                      color: isCorrect ? Colors.green : Colors.red,
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (question.questionPhoto != null &&
                              question.questionPhoto!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(question.questionPhoto!),
                                height: 150,
                                fit: BoxFit.cover,
                              ),
                            ),
                          if (question.questionPhoto != null &&
                              question.questionPhoto!.isNotEmpty)
                            const SizedBox(height: 12),
                          Text(
                            question.questionText,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildAnswerOption(
                            context,
                            'A',
                            question.optionA,
                            question.correctAnswer == 'A',
                            userAnswer == 'A',
                          ),
                          _buildAnswerOption(
                            context,
                            'B',
                            question.optionB,
                            question.correctAnswer == 'B',
                            userAnswer == 'B',
                          ),
                          _buildAnswerOption(
                            context,
                            'C',
                            question.optionC,
                            question.correctAnswer == 'C',
                            userAnswer == 'C',
                          ),
                          _buildAnswerOption(
                            context,
                            'D',
                            question.optionD,
                            question.correctAnswer == 'D',
                            userAnswer == 'D',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),

            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerOption(
    BuildContext context,
    String letter,
    String text,
    bool isCorrect,
    bool isSelected,
  ) {
    Color backgroundColor;
    Color textColor;
    IconData? icon;

    if (isCorrect) {
      backgroundColor = Colors.green.shade100;
      textColor = Colors.green.shade900;
      icon = Icons.check_circle;
    } else if (isSelected) {
      backgroundColor = Colors.red.shade100;
      textColor = Colors.red.shade900;
      icon = Icons.cancel;
    } else {
      backgroundColor = Colors.grey.shade100;
      textColor = Colors.black;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCorrect || isSelected ? textColor : Colors.grey.shade300,
          width: isCorrect || isSelected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: isCorrect || isSelected ? textColor : Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                letter,
                style: TextStyle(
                  color: isCorrect || isSelected ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: textColor,
                fontWeight: isSelected || isCorrect ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          if (icon != null)
            Icon(icon, color: textColor),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    if (minutes > 0) {
      return '${minutes}m ${secs}s';
    }
    return '${secs}s';
  }
}

