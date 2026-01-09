// Supabase Configuration (Optional)
// 
// To enable Supabase leaderboard & backup:
// 1. Create a Supabase project at https://supabase.com
// 2. Create a table named 'leaderboard' with columns:
//    - id (bigint, primary key, auto increment)
//    - quiz_id (bigint)
//    - user_name (text)
//    - score (real/double)
//    - completed_at (timestamp)
//    - duration (integer)
//    - photo_profile (text, nullable)
// 3. Update the URL and anon key below
// 4. Uncomment the initialization in main.dart
//
// Note: The app works completely offline without Supabase.
// Supabase is only used for global leaderboard and optional score backup.

class SupabaseConfig {
  // Supabase Project URL
  static const String supabaseUrl = 'https://nabmdejgocjgsaoudfoc.supabase.co';
  
  // Supabase Anon Key (public key)
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5hYm1kZWpnb2NqZ3Nhb3VkZm9jIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc4ODMxMDUsImV4cCI6MjA4MzQ1OTEwNX0.dOnE5nnHMNcvXFI8MZaSiqWxxiMUtcFCJieMY3_BeRA';
  
  // Enable/disable Supabase
  static const bool enabled = false;
}

