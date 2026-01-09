class QuizSession {
  final int? id;
  final int quizId;
  final String userName;
  final double score; // percentage score
  final DateTime completedAt;
  final int duration; // in seconds
  final String? photoProfile;

  QuizSession({
    this.id,
    required this.quizId,
    required this.userName,
    required this.score,
    required this.completedAt,
    required this.duration,
    this.photoProfile,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'quiz_id': quizId,
      'user_name': userName,
      'score': score,
      'completed_at': completedAt.toIso8601String(),
      'duration': duration,
      'photo_profile': photoProfile,
    };
  }

  factory QuizSession.fromMap(Map<String, dynamic> map) {
    return QuizSession(
      id: map['id'] as int?,
      quizId: map['quiz_id'] as int,
      userName: map['user_name'] as String,
      score: (map['score'] as num).toDouble(),
      completedAt: DateTime.parse(map['completed_at'] as String),
      duration: map['duration'] as int,
      photoProfile: map['photo_profile'] as String?,
    );
  }

  QuizSession copyWith({
    int? id,
    int? quizId,
    String? userName,
    double? score,
    DateTime? completedAt,
    int? duration,
    String? photoProfile,
  }) {
    return QuizSession(
      id: id ?? this.id,
      quizId: quizId ?? this.quizId,
      userName: userName ?? this.userName,
      score: score ?? this.score,
      completedAt: completedAt ?? this.completedAt,
      duration: duration ?? this.duration,
      photoProfile: photoProfile ?? this.photoProfile,
    );
  }
}


