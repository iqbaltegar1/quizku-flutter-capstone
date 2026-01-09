import '../models/quiz_session.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._init();
  dynamic _client;
  bool _initialized = false;

  SupabaseService._init();

  Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    if (_initialized) return;

    try {
      // Try to initialize Supabase if package is available
      // This will be optional - app works offline without Supabase
      // final supabase = await import('package:supabase_flutter/supabase_flutter.dart');
      // await supabase.Supabase.initialize(url: url, anonKey: anonKey);
      // _client = supabase.Supabase.instance.client;
      _initialized = true;
    } catch (e) {
      // Supabase not configured - app continues in offline mode
      print('Supabase not initialized: $e');
      _initialized = false;
    }
  }

  dynamic get client => _client;

  bool get isInitialized => _initialized;

  // Backup score to Supabase
  Future<void> backupScore(QuizSession session) async {
    if (!_initialized || _client == null) {
      // Silently fail if not initialized - offline-first approach
      // App continues to work offline
      return;
    }

    try {
      // Only execute if Supabase is properly initialized
      // For now, we'll skip actual Supabase calls since it's optional
      // In production, you would uncomment and configure:
      // await _client!.from('leaderboard').insert({...});
      print('Score backup to Supabase (not configured): ${session.score}%');
    } catch (e) {
      // Log error but don't throw - offline-first approach
      print('Error backing up score to Supabase: $e');
    }
  }

  // Get global leaderboard from Supabase
  Future<List<Map<String, dynamic>>> getGlobalLeaderboard({
    int? quizId,
    int limit = 50,
  }) async {
    if (!_initialized || _client == null) {
      // Return empty list if not configured
      return [];
    }

    try {
      // Supabase integration would go here
      // For now, return empty since Supabase is optional
      // In production, uncomment and configure:
      // var query = _client!.from('leaderboard').select();
      // if (quizId != null) {
      //   query = query.eq('quiz_id', quizId);
      // }
      // final response = await query.order('score', ascending: false).limit(limit).execute();
      // return List<Map<String, dynamic>>.from(response.data ?? []);
      return [];
    } catch (e) {
      print('Error fetching global leaderboard: $e');
      return [];
    }
  }

  // Sync local leaderboard to Supabase (batch upload)
  Future<void> syncLocalLeaderboard(List<QuizSession> sessions) async {
    if (!_initialized || _client == null || sessions.isEmpty) {
      return;
    }

    try {
      // Supabase sync would go here
      // For now, skip since Supabase is optional
      // In production, uncomment and configure:
      // final data = sessions.map((session) => {...}).toList();
      // await _client!.from('leaderboard').upsert(data);
      print('Syncing ${sessions.length} sessions to Supabase (not configured)');
    } catch (e) {
      print('Error syncing local leaderboard: $e');
    }
  }

  // Check internet connection
  Future<bool> checkConnection() async {
    if (!_initialized || _client == null) {
      return false;
    }

    try {
      // Check Supabase connection
      // For now, return false since not configured
      // await _client!.from('leaderboard').select().limit(1).execute();
      return false;
    } catch (e) {
      return false;
    }
  }
}
