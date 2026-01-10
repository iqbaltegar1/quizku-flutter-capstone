import 'dart:async';
import 'dart:io';
// (No explicit dart:core import)
import 'package:flutter/material.dart';
import '../services/database_service.dart';
import '../services/supabase_service.dart';
import '../services/session_storage_service.dart';
import '../models/quiz.dart';
import '../models/question.dart';
import '../models/quiz_session.dart';
import '../models/question_result.dart';
import 'quiz_result_screen.dart';

class QuizSessionScreen extends StatefulWidget {
  final int quizId;
  final String userName;
  final String? userPhotoPath;

  const QuizSessionScreen({
    super.key,
    required this.quizId,
    required this.userName,
    this.userPhotoPath,
  });

  @override
  State<QuizSessionScreen> createState() => _QuizSessionScreenState();
}

class _QuizSessionScreenState extends State<QuizSessionScreen> {
  bool _isLoading = true;
  Quiz? _quiz;
  List<Question> _questions = [];
  Map<int, String> _userAnswers =
      {}; // question_id -> answer ('A', 'B', 'C', 'D')
  int _currentQuestionIndex = 0;
  Timer? _timer;
  int _timeLeft = 0;
  int _elapsedTime = 0;
  int? _sessionId;

  @override
  void initState() {
    super.initState();
    _loadQuizData();
  }

  Future<void> _loadQuizData() async {
    final quiz = await DatabaseService.instance.readQuiz(widget.quizId);
    if (quiz != null) {
      final questions =
          await DatabaseService.instance.readQuestionsForQuiz(widget.quizId);

      // Check for existing incomplete session (resume functionality)
      await _checkForResume(questions);

      setState(() {
        _quiz = quiz;
        _questions = questions;
        if (_timeLeft == 0) {
          _timeLeft = quiz.timeLimit * 60; // Convert minutes to seconds
        }
        _isLoading = false;
      });
      _startTimer();
    } else {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quiz not found')),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _checkForResume(List<Question> questions) async {
    final savedSession = await SessionStorageService.instance
        .loadIncompleteSession(widget.quizId);

    if (savedSession != null && savedSession['userName'] == widget.userName) {
      // Ask user if they want to resume
      if (mounted) {
        final shouldResume = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Resume Quiz?'),
            content: Text(
              'You have an incomplete quiz session. Do you want to resume from question ${(savedSession['currentQuestionIndex'] as int) + 1}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Start Fresh'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Resume'),
              ),
            ],
          ),
        );

        if (shouldResume == true) {
          setState(() {
            _userAnswers =
                Map<int, String>.from(savedSession['userAnswers'] as Map);
            _currentQuestionIndex = savedSession['currentQuestionIndex'] as int;
            _timeLeft = savedSession['timeLeft'] as int;
            _elapsedTime = savedSession['elapsedTime'] as int;
          });
          // Clear saved session since we're resuming
          await SessionStorageService.instance
              .clearIncompleteSession(widget.quizId);
          return;
        }
      }
    }

    // Start fresh
    setState(() {
      _userAnswers = {};
    });
  }

  Future<void> _saveProgress() async {
    await SessionStorageService.instance.saveIncompleteSession(
      quizId: widget.quizId,
      userName: widget.userName,
      userAnswers: _userAnswers,
      currentQuestionIndex: _currentQuestionIndex,
      timeLeft: _timeLeft,
      elapsedTime: _elapsedTime,
    );
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        if (mounted) {
          setState(() {
            _timeLeft--;
            _elapsedTime++;
          });
        }
      } else {
        _timer?.cancel();
        _finishQuiz();
      }
    });
  }

  void _selectAnswer(String answer) {
    final currentQuestion = _questions[_currentQuestionIndex];
    setState(() {
      _userAnswers[currentQuestion.id!] = answer;
    });

    // Auto-advance to next question after short delay
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      if (_currentQuestionIndex < _questions.length - 1) {
        setState(() {
          _currentQuestionIndex++;
        });
      } else {
        _finishQuiz();
      }
    });
  }

  void _goToQuestion(int index) {
    if (index >= 0 && index < _questions.length) {
      setState(() {
        _currentQuestionIndex = index;
      });
    }
  }

  Future<void> _finishQuiz() async {
    _timer?.cancel();

    // Clear saved incomplete session since quiz is completed
    await SessionStorageService.instance.clearIncompleteSession(widget.quizId);

    if (_questions.isEmpty || _quiz == null) return;

    // Calculate score
    int correctCount = 0;
    final results = <QuestionResult>[];

    for (var question in _questions) {
      final userAnswer = _userAnswers[question.id] ?? '';
      final isCorrect =
          userAnswer.toUpperCase() == question.correctAnswer.toUpperCase();

      if (isCorrect) {
        correctCount++;
      }

      if (_sessionId != null) {
        results.add(QuestionResult(
          sessionId: _sessionId!,
          questionId: question.id!,
          userAnswer: userAnswer,
          isCorrect: isCorrect,
        ));
      }
    }

    final score = (_questions.isNotEmpty)
        ? (correctCount / _questions.length) * 100
        : 0.0;
    final duration = _elapsedTime;
    final completedAt = DateTime.now();

    // Create quiz session
    final session = QuizSession(
      quizId: widget.quizId,
      userName: widget.userName,
      score: score,
      completedAt: completedAt,
      duration: duration,
      photoProfile: widget.userPhotoPath,
    );

    _sessionId = await DatabaseService.instance.createQuizSession(session);

    // Save question results
    if (_sessionId != null) {
      for (var result in results) {
        await DatabaseService.instance.createQuestionResult(
          result.copyWith(sessionId: _sessionId!),
        );
      }
    }

    // Backup to Supabase
    if (_sessionId != null) {
      await SupabaseService.instance.backupScore(
        session.copyWith(id: _sessionId),
      );
    }

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => QuizResultScreen(
            session: session.copyWith(id: _sessionId),
            questions: _questions,
            userAnswers: _userAnswers,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Save progress when leaving screen
    if (_quiz != null && _questions.isNotEmpty && _userAnswers.isNotEmpty) {
      _saveProgress();
    }
    super.dispose();
  }

  void _onWillPop() async {
    // Ask confirmation before leaving
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Quiz?'),
        content:
            const Text('Your progress will be saved. You can resume later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _saveProgress();
              Navigator.pop(context, true);
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (shouldLeave == true && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_quiz == null || _questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Quiz')),
        body: const Center(child: Text('Quiz data is not available.')),
      );
    }

    final currentQuestion = _questions[_currentQuestionIndex];
    final minutes = (_timeLeft / 60).floor().toString().padLeft(2, '0');
    final seconds = (_timeLeft % 60).toString().padLeft(2, '0');
    final userAnswer = _userAnswers[currentQuestion.id];

    return WillPopScope(
      onWillPop: () async {
        _onWillPop();
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_quiz!.title),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _onWillPop,
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Chip(
                avatar: Icon(
                  Icons.timer_outlined,
                  color: _timeLeft < 60 ? Colors.red : null,
                ),
                label: Text(
                  '$minutes:$seconds',
                  style: TextStyle(
                    color: _timeLeft < 60 ? Colors.red : null,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // Progress indicator
            LinearProgressIndicator(
              value: (_currentQuestionIndex + 1) / _questions.length,
              minHeight: 4,
            ),

            // Question navigation pills
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _questions.length,
                itemBuilder: (context, index) {
                  final question = _questions[index];
                  final hasAnswer = _userAnswers.containsKey(question.id);
                  final isCurrent = index == _currentQuestionIndex;

                  return GestureDetector(
                    onTap: () => _goToQuestion(index),
                    child: Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? Theme.of(context).colorScheme.primary
                            : hasAnswer
                                ? Colors.green
                                : Colors.grey.shade300,
                        shape: BoxShape.circle,
                        border: isCurrent
                            ? Border.all(color: Colors.white, width: 2)
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: isCurrent || hasAnswer
                                ? Colors.white
                                : Colors.black,
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Question content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                    ),
                    const SizedBox(height: 16),

                    // Question photo
                    if (currentQuestion.questionPhoto != null &&
                        currentQuestion.questionPhoto!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(currentQuestion.questionPhoto!),
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const SizedBox(),
                        ),
                      ),

                    if (currentQuestion.questionPhoto != null &&
                        currentQuestion.questionPhoto!.isNotEmpty)
                      const SizedBox(height: 16),

                    Text(
                      currentQuestion.questionText,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 24),

                    // Options
                    _buildOptionButton(
                        'A', currentQuestion.optionA, userAnswer == 'A'),
                    const SizedBox(height: 12),
                    _buildOptionButton(
                        'B', currentQuestion.optionB, userAnswer == 'B'),
                    const SizedBox(height: 12),
                    _buildOptionButton(
                        'C', currentQuestion.optionC, userAnswer == 'C'),
                    const SizedBox(height: 12),
                    _buildOptionButton(
                        'D', currentQuestion.optionD, userAnswer == 'D'),
                    const SizedBox(height: 24),

                    // Navigation buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _currentQuestionIndex > 0
                              ? () => _goToQuestion(_currentQuestionIndex - 1)
                              : null,
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Previous'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _finishQuiz(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                          icon: const Icon(Icons.check),
                          label: const Text('Finish Quiz'),
                        ),
                        ElevatedButton.icon(
                          onPressed: _currentQuestionIndex <
                                  _questions.length - 1
                              ? () => _goToQuestion(_currentQuestionIndex + 1)
                              : null,
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Next'),
                        ),
                      ],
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

  Widget _buildOptionButton(String letter, String option, bool isSelected) {
    return Card(
      color: isSelected ? Theme.of(context).colorScheme.primaryContainer : null,
      elevation: isSelected ? 4 : 1,
      child: InkWell(
        onTap: () => _selectAnswer(letter),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.shade300,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  option,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
