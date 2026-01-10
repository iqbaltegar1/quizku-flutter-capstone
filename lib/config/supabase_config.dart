// Supabase Configuration (Hybrid Mode)
//
// To enable Supabase leaderboard & backup:
// 1. Create a Supabase project at https://supabase.com
// 2. Create a table named 'leaderboard' with this SQL:
//
//    create table leaderboard (
//      id uuid primary key default gen_random_uuid(),
//      user_name text,
//      score integer,
//      created_at timestamp default now()
//    );
//
// 3. Update the URL and anon key below
// 4. Set enabled to true
//
// Note: The app works in hybrid mode:
// - Local SQLite: Stores all quiz sessions with full details (quiz_id, duration, photo, etc.)
// - Supabase: Stores simplified leaderboard data for global rankings
// - App works offline without Supabase, but global leaderboard requires connection

class SupabaseConfig {
  // Supabase Project URL
  static const String supabaseUrl = 'https://nabmdejgocjgsaoudfoc.supabase.co';

  // Supabase Anon Key (public key)
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5hYm1kZWpnb2NqZ3Nhb3VkZm9jIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Njc4ODMxMDUsImV4cCI6MjA4MzQ1OTEwNX0.dOnE5nnHMNcvXFI8MZaSiqWxxiMUtcFCJieMY3_BeRA';

  // Enable/disable Supabase (set to true to enable hybrid mode)
  static const bool enabled = true;
}
