import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/quiz_session.dart';
import '../config/supabase_config.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._init();
  SupabaseClient? _client;
  bool _initialized = false;

  SupabaseService._init();

  Future<void> initialize({
    String? url,
    String? anonKey,
  }) async {
    if (_initialized) return;

    // Prefer provided values, otherwise fall back to SupabaseConfig
    final effectiveUrl = url ?? SupabaseConfig.supabaseUrl;
    final effectiveAnonKey = anonKey ?? SupabaseConfig.supabaseAnonKey;

    // If Supabase is disabled in config, do nothing
    if (!SupabaseConfig.enabled ||
        effectiveUrl.isEmpty ||
        effectiveAnonKey.isEmpty) {
      _initialized = false;
      print('Supabase disabled or not configured; running offline');
      return;
    }

    try {
      // Initialize Supabase
      await Supabase.initialize(
        url: effectiveUrl,
        anonKey: effectiveAnonKey,
      );
      _client = Supabase.instance.client;
      _initialized = true;
      print('Supabase initialized successfully');
      // Try to ensure we have an authenticated guest session so INSERTs
      // that require authentication can succeed. This is best-effort: if it
      // fails we still continue in offline/anon mode.
      try {
        await _ensureGuestAuth();
      } catch (e) {
        print('Guest auth attempt failed: $e');
      }
    } catch (e) {
      // Supabase not configured - app continues in offline mode
      print('Supabase not initialized: $e');
      _initialized = false;
    }
  }

  // Try to create/sign-in a temporary guest user so we have an authenticated
  // session. Uses dynamic invocation to avoid strict dependency on the
  // supabase_flutter auth API shape across versions. This is best-effort;
  // failures are non-fatal and the app will continue to work in anon mode.
  Future<bool> _ensureGuestAuth() async {
    if (!_initialized || _client == null) return false;

    try {
      final auth = (_client!.auth) as dynamic;

      // If there's already a current user/session, we're done
      try {
        final currentUser = auth.currentUser ?? auth.user;
        if (currentUser != null) return true;
      } catch (_) {}

      // Generate ephemeral credentials
      final ts = DateTime.now().millisecondsSinceEpoch;
      final guestEmail = 'guest+$ts@local.quizku';
      final guestPassword = 'Guest-${ts}';

      // Try signUp first (may auto-sign-in depending on project settings)
      try {
        await auth.signUp(email: guestEmail, password: guestPassword);
      } catch (_) {}

      // If signUp didn't create a session, try signIn with password
      try {
        await auth.signInWithPassword(
            email: guestEmail, password: guestPassword);
      } catch (_) {
        try {
          // Some versions use signIn(email:..., password:...)
          await auth.signIn(email: guestEmail, password: guestPassword);
        } catch (_) {}
      }

      // Check again for current user/session
      try {
        final currentUser = auth.currentUser ?? auth.user;
        return currentUser != null;
      } catch (_) {
        return false;
      }
    } catch (e) {
      print('ensureGuestAuth error: $e');
      return false;
    }
  }

  SupabaseClient? get client => _client;

  bool get isInitialized => _initialized;

  // Backup score to Supabase (Hybrid mode: local SQLite + Supabase)
  // Maps QuizSession to simplified leaderboard structure:
  // - user_name: session.userName
  // - score: session.score as integer (percentage)
  // - created_at: session.completedAt
  Future<void> backupScore(QuizSession session) async {
    if (!_initialized || _client == null) {
      // Silently fail if not initialized - offline-first approach
      // App continues to work offline, data is saved locally in SQLite
      print('Supabase not initialized, score saved locally only');
      return;
    }

    try {
      // Insert into Supabase leaderboard table
      // Note: Table structure is simplified (uuid, user_name, score, created_at)
      // QuizSession has more fields but they stay in local SQLite
      await _client!.from('leaderboard').insert({
        'user_name': session.userName,
        'score': session.score.toInt(), // Convert to integer
        'created_at': session.completedAt.toIso8601String(),
      });
      print(
          'Score backed up to Supabase: ${session.userName} - ${session.score}%');
    } catch (e) {
      // Log error but don't throw - hybrid approach: local data is still saved
      print('Error backing up score to Supabase: $e');
      // App continues to work - data is already saved locally in SQLite
    }
  }

  // Get global leaderboard from Supabase
  // Returns simplified leaderboard data ordered by score (descending)
  Future<List<Map<String, dynamic>>> getGlobalLeaderboard({
    int limit = 50,
  }) async {
    if (!_initialized || _client == null) {
      // Return empty list if not configured
      return [];
    }

    try {
      // Query Supabase leaderboard table
      // Order by score descending, limit results
      final List<dynamic> response = await _client!
          .from('leaderboard')
          .select()
          .order('score', ascending: false)
          .limit(limit);

      if (response.isNotEmpty) {
        return response.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      print('Error fetching global leaderboard: $e');
      return [];
    }
  }

  // Sync local leaderboard to Supabase (batch upload for hybrid mode)
  // Uploads all local quiz sessions to Supabase leaderboard
  // Maps QuizSession to simplified leaderboard structure
  Future<void> syncLocalLeaderboard(List<QuizSession> sessions) async {
    if (!_initialized || _client == null || sessions.isEmpty) {
      return;
    }

    try {
      // Map QuizSession to leaderboard format
      final data = sessions
          .map((session) => {
                'user_name': session.userName,
                'score': session.score.toInt(), // Convert to integer
                'created_at': session.completedAt.toIso8601String(),
              })
          .toList();

      // Insert all records (or upsert if you want to update existing)
      await _client!.from('leaderboard').insert(data);
      print('Synced ${sessions.length} sessions to Supabase');
    } catch (e) {
      print('Error syncing local leaderboard to Supabase: $e');
      // Don't throw - hybrid mode means local data is still available
    }
  }

  // Check Supabase connection
  Future<bool> checkConnection() async {
    if (!_initialized || _client == null) {
      return false;
    }

    try {
      // Try to query Supabase to check connection
      await _client!.from('leaderboard').select().limit(1);
      return true;
    } catch (e) {
      print('Supabase connection check failed: $e');
      return false;
    }
  }

  // Get leaderboard count from Supabase
  Future<int> getLeaderboardCount() async {
    if (!_initialized || _client == null) {
      return 0;
    }

    try {
      final response = await _client!.from('leaderboard').select('id');

      return (response as List).length;
    } catch (e) {
      print('Error getting leaderboard count: $e');
      return 0;
    }
  }
}
