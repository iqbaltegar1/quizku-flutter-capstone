class QuestionResult {
  final int? id;
  final int sessionId;
  final int questionId;
  final String userAnswer; // 'A', 'B', 'C', or 'D'
  final bool isCorrect;

  QuestionResult({
    this.id,
    required this.sessionId,
    required this.questionId,
    required this.userAnswer,
    required this.isCorrect,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'question_id': questionId,
      'user_answer': userAnswer,
      'is_correct': isCorrect ? 1 : 0,
    };
  }

  factory QuestionResult.fromMap(Map<String, dynamic> map) {
    return QuestionResult(
      id: map['id'] as int?,
      sessionId: map['session_id'] as int,
      questionId: map['question_id'] as int,
      userAnswer: map['user_answer'] as String,
      isCorrect: (map['is_correct'] as int) == 1,
    );
  }

  QuestionResult copyWith({
    int? id,
    int? sessionId,
    int? questionId,
    String? userAnswer,
    bool? isCorrect,
  }) {
    return QuestionResult(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      questionId: questionId ?? this.questionId,
      userAnswer: userAnswer ?? this.userAnswer,
      isCorrect: isCorrect ?? this.isCorrect,
    );
  }
}


