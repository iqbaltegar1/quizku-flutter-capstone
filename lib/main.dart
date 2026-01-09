import 'package:flutter/material.dart';
import 'package:quizku/screens/home_screen.dart';
import 'package:quizku/services/supabase_service.dart';
import 'package:quizku/config/supabase_config.dart';

void main() async {
  // Pastikan binding Flutter telah diinisialisasi sebelum menjalankan aplikasi.
  // Ini penting untuk plugin seperti sqflite.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase (optional - app works offline without it)
  if (SupabaseConfig.enabled) {
    try {
      await SupabaseService.instance.initialize(
        url: SupabaseConfig.supabaseUrl,
        anonKey: SupabaseConfig.supabaseAnonKey,
      );
    } catch (e) {
      // Supabase initialization failed - app continues in offline mode
      print('Supabase initialization failed: $e');
    }
  }

  runApp(const QuizKuApp());
}

class QuizKuApp extends StatelessWidget {
  const QuizKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'QuizKu',
      theme: ThemeData(
        // Aktifkan Material 3
        useMaterial3: true,
        // Tentukan skema warna aplikasi dari warna dasar (seed color)
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueAccent,
          brightness: Brightness.light,
        ),
        // Kustomisasi tema lain jika diperlukan
        appBarTheme: const AppBarTheme(
          elevation: 2,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      // Layar utama aplikasi
      home: const HomeScreen(),
    );
  }
}
