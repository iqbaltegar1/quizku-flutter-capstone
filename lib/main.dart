import 'package:flutter/material.dart';
import 'package:quizku/screens/home_screen.dart';
import 'package:quizku/services/supabase_service.dart';

void main() async {
  // Pastikan binding Flutter telah diinisialisasi sebelum menjalankan aplikasi.
  WidgetsFlutterBinding.ensureInitialized();

  // PERBAIKAN: Panggil initialize() tanpa parameter.
  // SupabaseService akan membaca konfigurasi dari SupabaseConfig secara internal.
  await SupabaseService.instance.initialize();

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
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueAccent,
          brightness: Brightness.light,
        ),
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
      home: const HomeScreen(),
    );
  }
}
