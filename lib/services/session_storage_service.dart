import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class SessionStorageService {
  static final SessionStorageService instance = SessionStorageService._init();
  SharedPreferences? _prefs;

  SessionStorageService._init();

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  // Save incomplete quiz session
  Future<void> saveIncompleteSession({
    required int quizId,
    required String userName,
    required Map<int, String> userAnswers,
    required int currentQuestionIndex,
    required int timeLeft,
    required int elapsedTime,
  }) async {
    await init();
    final key = 'incomplete_session_$quizId';
    final data = {
      'quizId': quizId,
      'userName': userName,
      'userAnswers': userAnswers.map((k, v) => MapEntry(k.toString(), v)),
      'currentQuestionIndex': currentQuestionIndex,
      'timeLeft': timeLeft,
      'elapsedTime': elapsedTime,
      'timestamp': DateTime.now().toIso8601String(),
    };
    await _prefs!.setString(key, jsonEncode(data));
  }

  // Load incomplete quiz session
  Future<Map<String, dynamic>?> loadIncompleteSession(int quizId) async {
    await init();
    final key = 'incomplete_session_$quizId';
    final dataString = _prefs!.getString(key);
    if (dataString != null) {
      final data = jsonDecode(dataString) as Map<String, dynamic>;
      // Check if session is not too old (e.g., 24 hours)
      final timestamp = DateTime.parse(data['timestamp'] as String);
      final now = DateTime.now();
      if (now.difference(timestamp).inHours < 24) {
        // Convert userAnswers back to Map<int, String>
        final userAnswersMap = (data['userAnswers'] as Map).map(
          (k, v) => MapEntry(int.parse(k.toString()), v.toString()),
        );
        data['userAnswers'] = userAnswersMap;
        return data;
      } else {
        // Session expired, remove it
        await _prefs!.remove(key);
      }
    }
    return null;
  }

  // Clear incomplete session
  Future<void> clearIncompleteSession(int quizId) async {
    await init();
    final key = 'incomplete_session_$quizId';
    await _prefs!.remove(key);
  }

  // Get all incomplete sessions
  Future<List<int>> getIncompleteQuizIds() async {
    await init();
    final keys =
        _prefs!.getKeys().where((key) => key.startsWith('incomplete_session_'));
    return keys
        .map((key) {
          final quizIdString = key.replaceFirst('incomplete_session_', '');
          return int.tryParse(quizIdString) ?? 0;
        })
        .where((id) => id > 0)
        .toList();
  }
}
