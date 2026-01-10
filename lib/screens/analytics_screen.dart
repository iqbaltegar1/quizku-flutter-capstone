import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/database_service.dart';
import '../services/supabase_service.dart';
import '../models/quiz_session.dart';
import '../models/quiz.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<QuizSession>> _sessionsFuture;
  late Future<List<QuizSession>> _leaderboardFuture;
  List<QuizSession> _globalLeaderboard = [];
  bool _isLoadingGlobalLeaderboard = false;
  bool _supabaseAvailable = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _sessionsFuture = DatabaseService.instance.readAllQuizSessions();
      _leaderboardFuture = DatabaseService.instance.readAllQuizSessions();
    });
    _loadGlobalLeaderboard();
  }

  Future<void> _loadGlobalLeaderboard() async {
    setState(() {
      _isLoadingGlobalLeaderboard = true;
    });
    try {
      // Check Supabase connectivity first so we can show a better message
      _supabaseAvailable = await SupabaseService.instance.checkConnection();

      if (!_supabaseAvailable) {
        setState(() {
          _globalLeaderboard = [];
          _isLoadingGlobalLeaderboard = false;
        });
        return;
      }
      final globalData = await SupabaseService.instance.getGlobalLeaderboard();
      setState(() {
        _globalLeaderboard = globalData.map((map) {
          // Map Supabase leaderboard data to QuizSession
          // Supabase table structure: id (uuid), user_name (text), score (integer), created_at (timestamp)
          // QuizSession requires more fields, so we use defaults for missing data
          return QuizSession(
            id: null, // UUID from Supabase is not compatible with int id
            quizId: 0, // Not stored in simplified leaderboard table
            userName: map['user_name'] as String? ?? 'Unknown',
            score: ((map['score'] as num?)?.toDouble() ?? 0.0),
            completedAt: map['created_at'] != null
                ? DateTime.parse(map['created_at'] as String)
                : DateTime.now(),
            duration: 0, // Not stored in simplified leaderboard table
            photoProfile: null, // Not stored in simplified leaderboard table
          );
        }).toList();
        _isLoadingGlobalLeaderboard = false;
      });
    } catch (e) {
      print('Error loading global leaderboard: $e');
      setState(() {
        _isLoadingGlobalLeaderboard = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics & Leaderboard'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.history), text: 'History'),
            Tab(icon: Icon(Icons.show_chart), text: 'Performance'),
            Tab(icon: Icon(Icons.emoji_events), text: 'Leaderboard'),
            Tab(icon: Icon(Icons.badge), text: 'Badges'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHistoryTab(),
          _buildPerformanceTab(),
          _buildLeaderboardTab(),
          _buildBadgesTab(),
        ],
      ),
    );
  }

  Widget _buildHistoryTab() {
    return FutureBuilder<List<QuizSession>>(
      future: _sessionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
              child: Text('No quiz history yet. Start taking quizzes!'));
        } else {
          final sessions = snapshot.data!;
          return Column(
            children: [
              // Export buttons
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _exportToCSV(sessions),
                      icon: const Icon(Icons.file_download),
                      label: const Text('Export CSV'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _exportToPDF(sessions),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Export PDF'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _refreshData(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: sessions.length,
                    itemBuilder: (context, index) {
                      final session = sessions[index];
                      return FutureBuilder<Quiz?>(
                        future:
                            DatabaseService.instance.readQuiz(session.quizId),
                        builder: (context, quizSnapshot) {
                          final quizTitle = quizSnapshot.hasData
                              ? quizSnapshot.data!.title
                              : 'Quiz ${session.quizId}';
                          return Card(
                            margin: const EdgeInsets.symmetric(
                                vertical: 4, horizontal: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getScoreColor(session.score),
                                child: Text(
                                  '${session.score.toInt()}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(
                                quizTitle,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('User: ${session.userName}'),
                                  Text(
                                    DateFormat('MMM dd, yyyy HH:mm')
                                        .format(session.completedAt),
                                  ),
                                  Text(
                                      'Duration: ${_formatDuration(session.duration)}'),
                                ],
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${session.score.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: _getScoreColor(session.score),
                                    ),
                                  ),
                                  Text(
                                    session.score >= 90
                                        ? 'Excellent'
                                        : session.score >= 70
                                            ? 'Good'
                                            : session.score >= 50
                                                ? 'Average'
                                                : 'Needs Improvement',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        }
      },
    );
  }

  Widget _buildPerformanceTab() {
    return FutureBuilder<List<QuizSession>>(
      future: _sessionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No performance data yet.'));
        } else {
          final sessions = snapshot.data!;
          final scores = sessions.map((s) => s.score).toList();
          final labels = List.generate(
            sessions.length > 10 ? 10 : sessions.length,
            (index) => 'Q${index + 1}',
          );

          // Calculate statistics
          final avgScore = scores.reduce((a, b) => a + b) / scores.length;
          final maxScore = scores.reduce((a, b) => a > b ? a : b);
          final minScore = scores.reduce((a, b) => a < b ? a : b);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Statistics Cards
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard('Average',
                          avgScore.toStringAsFixed(1), Icons.trending_up),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard('Highest',
                          maxScore.toStringAsFixed(1), Icons.arrow_upward),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard('Lowest',
                          minScore.toStringAsFixed(1), Icons.arrow_downward),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                          'Total Quizzes', '${sessions.length}', Icons.quiz),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Performance Chart
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Score Trend',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 300,
                          child: LineChart(
                            LineChartData(
                              gridData: const FlGridData(show: true),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 40,
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 30,
                                    getTitlesWidget: (value, meta) {
                                      final index = value.toInt();
                                      if (index >= 0 && index < labels.length) {
                                        return Text(labels[index],
                                            style:
                                                const TextStyle(fontSize: 10));
                                      }
                                      return const Text('');
                                    },
                                  ),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(show: true),
                              minY: 0,
                              maxY: 100,
                              lineBarsData: [
                                LineChartBarData(
                                  spots: List.generate(
                                    scores.length > 10 ? 10 : scores.length,
                                    (index) =>
                                        FlSpot(index.toDouble(), scores[index]),
                                  ),
                                  isCurved: true,
                                  color: Theme.of(context).colorScheme.primary,
                                  barWidth: 3,
                                  dotData: const FlDotData(show: true),
                                  belowBarData: BarAreaData(show: false),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  Widget _buildLeaderboardTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Local'),
              Tab(text: 'Global'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildLocalLeaderboard(),
                _buildGlobalLeaderboard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocalLeaderboard() {
    return FutureBuilder<List<QuizSession>>(
      future: _leaderboardFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No leaderboard data yet.'));
        } else {
          final sessions = snapshot.data!;
          final sortedSessions = List<QuizSession>.from(sessions)
            ..sort((a, b) => b.score.compareTo(a.score));

          return RefreshIndicator(
            onRefresh: () async => _refreshData(),
            child: ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: sortedSessions.length,
              itemBuilder: (context, index) {
                final session = sortedSessions[index];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  color: index < 3 ? _getRankColor(index) : null,
                  child: ListTile(
                    leading: Stack(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: index < 3
                              ? Colors.white
                              : Theme.of(context).colorScheme.primary,
                          backgroundImage: session.photoProfile != null &&
                                  session.photoProfile!.isNotEmpty
                              ? FileImage(File(session.photoProfile!))
                              : null,
                          child: session.photoProfile == null ||
                                  session.photoProfile!.isEmpty
                              ? Text(
                                  '#${index + 1}',
                                  style: TextStyle(
                                    color: index < 3
                                        ? _getRankColor(index)
                                        : Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        if (index < 3)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.white,
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: _getRankColor(index),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    title: Text(
                      session.userName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: FutureBuilder<Quiz?>(
                      future: DatabaseService.instance.readQuiz(session.quizId),
                      builder: (context, quizSnapshot) {
                        return Text(
                          quizSnapshot.hasData
                              ? quizSnapshot.data!.title
                              : 'Quiz ${session.quizId}',
                        );
                      },
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${session.score.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          DateFormat('MM/dd').format(session.completedAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        }
      },
    );
  }

  Widget _buildGlobalLeaderboard() {
    if (_isLoadingGlobalLeaderboard) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_globalLeaderboard.isEmpty) {
      // Differentiate between 'no data' and 'no connection'
      if (!_supabaseAvailable) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.cloud_off, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                'Global leaderboard unavailable',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 8),
              Text(
                'Connect to Supabase to enable global leaderboard',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      }

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events_outlined,
                size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No global leaderboard data yet',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'Play quizzes to upload scores to the global leaderboard',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadGlobalLeaderboard(),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: _globalLeaderboard.length,
        itemBuilder: (context, index) {
          final session = _globalLeaderboard[index];
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
            color: index < 3 ? _getRankColor(index) : null,
            child: ListTile(
              leading: Stack(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: index < 3
                        ? Colors.white
                        : Theme.of(context).colorScheme.primary,
                    backgroundImage: session.photoProfile != null &&
                            session.photoProfile!.isNotEmpty
                        ? FileImage(File(session.photoProfile!))
                        : null,
                    child: session.photoProfile == null ||
                            session.photoProfile!.isEmpty
                        ? Text(
                            '#${index + 1}',
                            style: TextStyle(
                              color: index < 3
                                  ? _getRankColor(index)
                                  : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  if (index < 3)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: Colors.white,
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: _getRankColor(index),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              title: Text(
                session.userName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('Quiz ID: ${session.quizId}'),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${session.score.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    DateFormat('MM/dd').format(session.completedAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBadgesTab() {
    return FutureBuilder<List<QuizSession>>(
      future: _sessionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Complete quizzes to earn badges!'));
        } else {
          final sessions = snapshot.data!;
          final badges = _calculateBadges(sessions);

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              Text(
                'Your Badges',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1,
                ),
                itemCount: badges.length,
                itemBuilder: (context, index) {
                  final badge = badges[index];
                  return Card(
                    color: badge['earned'] as bool
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Colors.grey.shade200,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          badge['icon'] as IconData,
                          size: 48,
                          color: badge['earned'] as bool
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          badge['title'] as String,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: badge['earned'] as bool
                                ? Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                : Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          badge['description'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: badge['earned'] as bool
                                ? Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                : Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        }
      },
    );
  }

  List<Map<String, dynamic>> _calculateBadges(List<QuizSession> sessions) {
    final totalQuizzes = sessions.length;
    final perfectScores = sessions.where((s) => s.score == 100).length;
    final highScores = sessions.where((s) => s.score >= 90).length;
    final avgScore =
        sessions.map((s) => s.score).reduce((a, b) => a + b) / sessions.length;

    return [
      {
        'title': 'First Quiz',
        'description': 'Complete 1 quiz',
        'icon': Icons.star,
        'earned': totalQuizzes >= 1,
      },
      {
        'title': 'Quick Learner',
        'description': 'Complete 5 quizzes',
        'icon': Icons.trending_up,
        'earned': totalQuizzes >= 5,
      },
      {
        'title': 'Quiz Master',
        'description': 'Complete 10 quizzes',
        'icon': Icons.emoji_events,
        'earned': totalQuizzes >= 10,
      },
      {
        'title': 'Perfect Score',
        'description': 'Get 100% on a quiz',
        'icon': Icons.verified,
        'earned': perfectScores > 0,
      },
      {
        'title': 'High Achiever',
        'description': 'Get 5 scores ≥ 90%',
        'icon': Icons.diamond,
        'earned': highScores >= 5,
      },
      {
        'title': 'Consistent',
        'description': 'Average score ≥ 80%',
        'icon': Icons.show_chart,
        'earned': avgScore >= 80,
      },
    ];
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 90) return Colors.green;
    if (score >= 70) return Colors.blue;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 0:
        return Colors.amber;
      case 1:
        return Colors.grey.shade400;
      case 2:
        return Colors.brown.shade300;
      default:
        return Colors.blue;
    }
  }

  // ignore: unused_element
  Future<Map<String, List<double>>> _getScoresByCategory(
      List<QuizSession> sessions) async {
    final categoryScores = <String, List<double>>{};

    for (var session in sessions) {
      final quiz = await DatabaseService.instance.readQuiz(session.quizId);
      if (quiz != null) {
        final category = quiz.category;
        if (!categoryScores.containsKey(category)) {
          categoryScores[category] = [];
        }
        categoryScores[category]!.add(session.score);
      }
    }

    return categoryScores;
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    if (minutes > 0) {
      return '${minutes}m ${secs}s';
    }
    return '${secs}s';
  }

  Future<void> _exportToCSV(List<QuizSession> sessions) async {
    try {
      final List<List<dynamic>> csvData = [
        [
          'Date',
          'User',
          'Quiz ID',
          'Score (%)',
          'Duration (s)',
          'Completed At'
        ],
      ];

      for (var session in sessions) {
        csvData.add([
          DateFormat('yyyy-MM-dd').format(session.completedAt),
          session.userName,
          session.quizId,
          session.score.toStringAsFixed(2),
          session.duration,
          session.completedAt.toIso8601String(),
        ]);
      }

      final csvConverter = const ListToCsvConverter();
      final csvString = csvConverter.convert(csvData);
      final directory = await getApplicationDocumentsDirectory();
      final file = File(
          '${directory.path}/quiz_history_${DateTime.now().millisecondsSinceEpoch}.csv');

      await file.writeAsString(csvString);

      if (mounted) {
        final xFile = XFile(file.path);
        await Share.shareXFiles(
          [xFile],
          text: 'Quiz History Export',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV exported successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting CSV: $e')),
        );
      }
    }
  }

  Future<void> _exportToPDF(List<QuizSession> sessions) async {
    try {
      final pdf = pw.Document();
      final now = DateTime.now();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text(
                'Quiz History Report',
                style:
                    pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Generated: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(now)}',
              style: pw.TextStyle(fontSize: 12),
            ),
            pw.SizedBox(height: 20),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Date',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'User',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Quiz ID',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Score',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(8),
                      child: pw.Text(
                        'Duration',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                ...sessions.map((session) => pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(DateFormat('yyyy-MM-dd')
                              .format(session.completedAt)),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(session.userName),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(session.quizId.toString()),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child:
                              pw.Text('${session.score.toStringAsFixed(1)}%'),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(_formatDuration(session.duration)),
                        ),
                      ],
                    )),
              ],
            ),
          ],
        ),
      );

      final directory = await getApplicationDocumentsDirectory();
      final file = File(
          '${directory.path}/quiz_history_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      if (mounted) {
        final xFile = XFile(file.path);
        await Share.shareXFiles(
          [xFile],
          text: 'Quiz History Export',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF exported successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting PDF: $e')),
        );
      }
    }
  }
}
