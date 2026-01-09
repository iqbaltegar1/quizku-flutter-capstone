class Quiz {
  final int? id;
  final String title;
  final String category;
  final String difficulty;
  final int timeLimit; // in minutes
  final String? photoUrl;

  Quiz({
    this.id,
    required this.title,
    required this.category,
    required this.difficulty,
    required this.timeLimit,
    this.photoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'difficulty': difficulty,
      'time_limit': timeLimit,
      'photo_url': photoUrl,
    };
  }

  factory Quiz.fromMap(Map<String, dynamic> map) {
    return Quiz(
      id: map['id'] as int?,
      title: map['title'] as String,
      category: map['category'] as String,
      difficulty: map['difficulty'] as String,
      timeLimit: map['time_limit'] as int,
      photoUrl: map['photo_url'] as String?,
    );
  }

  Quiz copyWith({
    int? id,
    String? title,
    String? category,
    String? difficulty,
    int? timeLimit,
    String? photoUrl,
  }) {
    return Quiz(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      timeLimit: timeLimit ?? this.timeLimit,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}


