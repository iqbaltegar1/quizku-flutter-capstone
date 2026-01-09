import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/quiz.dart';
import '../models/question.dart';
import '../models/quiz_session.dart';
import '../models/question_result.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('quizku.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Create Quizzes table
    await db.execute('''
      CREATE TABLE quizzes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        time_limit INTEGER NOT NULL,
        photo_url TEXT
      )
    ''');

    // Create Questions table
    await db.execute('''
      CREATE TABLE questions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quiz_id INTEGER NOT NULL,
        question_text TEXT NOT NULL,
        question_photo TEXT,
        option_a TEXT NOT NULL,
        option_b TEXT NOT NULL,
        option_c TEXT NOT NULL,
        option_d TEXT NOT NULL,
        correct_answer TEXT NOT NULL,
        FOREIGN KEY (quiz_id) REFERENCES quizzes (id) ON DELETE CASCADE
      )
    ''');

    // Create Quiz_Sessions table
    await db.execute('''
      CREATE TABLE quiz_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quiz_id INTEGER NOT NULL,
        user_name TEXT NOT NULL,
        score REAL NOT NULL,
        completed_at TEXT NOT NULL,
        duration INTEGER NOT NULL,
        photo_profile TEXT,
        FOREIGN KEY (quiz_id) REFERENCES quizzes (id)
      )
    ''');

    // Create Question_Results table
    await db.execute('''
      CREATE TABLE question_results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        session_id INTEGER NOT NULL,
        question_id INTEGER NOT NULL,
        user_answer TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        FOREIGN KEY (session_id) REFERENCES quiz_sessions (id) ON DELETE CASCADE,
        FOREIGN KEY (question_id) REFERENCES questions (id)
      )
    ''');

    // Create indexes for better performance
    await db.execute('CREATE INDEX idx_questions_quiz_id ON questions(quiz_id)');
    await db.execute('CREATE INDEX idx_sessions_quiz_id ON quiz_sessions(quiz_id)');
    await db.execute('CREATE INDEX idx_results_session_id ON question_results(session_id)');
    await db.execute('CREATE INDEX idx_results_question_id ON question_results(question_id)');
  }

  // Quiz CRUD operations
  Future<int> createQuiz(Quiz quiz) async {
    final db = await database;
    return await db.insert('quizzes', quiz.toMap());
  }

  Future<Quiz?> readQuiz(int id) async {
    final db = await database;
    final maps = await db.query(
      'quizzes',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Quiz.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Quiz>> readAllQuizzes() async {
    final db = await database;
    final maps = await db.query('quizzes', orderBy: 'id DESC');
    return maps.map((map) => Quiz.fromMap(map)).toList();
  }

  Future<int> updateQuiz(Quiz quiz) async {
    final db = await database;
    return await db.update(
      'quizzes',
      quiz.toMap(),
      where: 'id = ?',
      whereArgs: [quiz.id],
    );
  }

  Future<int> deleteQuiz(int id) async {
    final db = await database;
    // Delete related questions first (CASCADE should handle this, but explicit for safety)
    await db.delete('questions', where: 'quiz_id = ?', whereArgs: [id]);
    return await db.delete('quizzes', where: 'id = ?', whereArgs: [id]);
  }

  // Question CRUD operations
  Future<int> createQuestion(Question question) async {
    final db = await database;
    return await db.insert('questions', question.toMap());
  }

  Future<Question?> readQuestion(int id) async {
    final db = await database;
    final maps = await db.query(
      'questions',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return Question.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Question>> readQuestionsForQuiz(int quizId) async {
    final db = await database;
    final maps = await db.query(
      'questions',
      where: 'quiz_id = ?',
      whereArgs: [quizId],
      orderBy: 'id ASC',
    );
    return maps.map((map) => Question.fromMap(map)).toList();
  }

  Future<int> updateQuestion(Question question) async {
    final db = await database;
    return await db.update(
      'questions',
      question.toMap(),
      where: 'id = ?',
      whereArgs: [question.id],
    );
  }

  Future<int> deleteQuestion(int id) async {
    final db = await database;
    return await db.delete('questions', where: 'id = ?', whereArgs: [id]);
  }

  // Quiz Session operations
  Future<int> createQuizSession(QuizSession session) async {
    final db = await database;
    return await db.insert('quiz_sessions', session.toMap());
  }

  Future<QuizSession?> readQuizSession(int id) async {
    final db = await database;
    final maps = await db.query(
      'quiz_sessions',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return QuizSession.fromMap(maps.first);
    }
    return null;
  }

  Future<List<QuizSession>> readAllQuizSessions() async {
    final db = await database;
    final maps = await db.query(
      'quiz_sessions',
      orderBy: 'completed_at DESC',
    );
    return maps.map((map) => QuizSession.fromMap(map)).toList();
  }

  Future<List<QuizSession>> readQuizSessionsByQuiz(int quizId) async {
    final db = await database;
    final maps = await db.query(
      'quiz_sessions',
      where: 'quiz_id = ?',
      whereArgs: [quizId],
      orderBy: 'score DESC, completed_at DESC',
    );
    return maps.map((map) => QuizSession.fromMap(map)).toList();
  }

  Future<List<QuizSession>> readQuizSessionsByUser(String userName) async {
    final db = await database;
    final maps = await db.query(
      'quiz_sessions',
      where: 'user_name = ?',
      whereArgs: [userName],
      orderBy: 'completed_at DESC',
    );
    return maps.map((map) => QuizSession.fromMap(map)).toList();
  }

  // Question Result operations
  Future<int> createQuestionResult(QuestionResult result) async {
    final db = await database;
    return await db.insert('question_results', result.toMap());
  }

  Future<List<QuestionResult>> readQuestionResultsForSession(int sessionId) async {
    final db = await database;
    final maps = await db.query(
      'question_results',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'question_id ASC',
    );
    return maps.map((map) => QuestionResult.fromMap(map)).toList();
  }

  Future<List<QuestionResult>> readAllQuestionResults() async {
    final db = await database;
    final maps = await db.query('question_results', orderBy: 'session_id DESC, question_id ASC');
    return maps.map((map) => QuestionResult.fromMap(map)).toList();
  }

  // Helper methods
  Future<void> close() async {
    final db = await database;
    await db.close();
  }

  // Get statistics
  Future<Map<String, dynamic>> getQuizStatistics(int quizId) async {
    final sessions = await readQuizSessionsByQuiz(quizId);
    
    if (sessions.isEmpty) {
      return {
        'totalAttempts': 0,
        'averageScore': 0.0,
        'highestScore': 0.0,
        'lowestScore': 0.0,
      };
    }

    final scores = sessions.map((s) => s.score).toList();
    final averageScore = scores.reduce((a, b) => a + b) / scores.length;
    final highestScore = scores.reduce((a, b) => a > b ? a : b);
    final lowestScore = scores.reduce((a, b) => a < b ? a : b);

    return {
      'totalAttempts': sessions.length,
      'averageScore': averageScore,
      'highestScore': highestScore,
      'lowestScore': lowestScore,
    };
  }

  Future<Map<String, dynamic>> getUserStatistics(String userName) async {
    final sessions = await readQuizSessionsByUser(userName);
    
    if (sessions.isEmpty) {
      return {
        'totalQuizzes': 0,
        'averageScore': 0.0,
        'highestScore': 0.0,
        'totalTime': 0,
      };
    }

    final scores = sessions.map((s) => s.score).toList();
    final averageScore = scores.reduce((a, b) => a + b) / scores.length;
    final highestScore = scores.reduce((a, b) => a > b ? a : b);
    final totalTime = sessions.map((s) => s.duration).reduce((a, b) => a + b);

    return {
      'totalQuizzes': sessions.length,
      'averageScore': averageScore,
      'highestScore': highestScore,
      'totalTime': totalTime,
    };
  }
}

